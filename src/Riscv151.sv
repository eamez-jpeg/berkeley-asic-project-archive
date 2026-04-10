`default_nettype none

import const_pkg::*;
import opcode_pkg::*;

module Riscv151 (
  input  logic        clk,
  input  logic        reset,

  // Memory system ports
  output logic [31:0] dcache_addr,
  output logic [31:0] icache_addr,
  output logic [3:0]  dcache_we,
  output logic        dcache_re,
  output logic        icache_re,
  output logic [31:0] dcache_din,
  input  logic [31:0] dcache_dout,
  input  logic [31:0] icache_dout,
  input  logic        stall,
  output logic [31:0] csr
);


// --- Fetch/Decode Wires --- 
logic [31:0] fd_pc;
logic [31:0] fd_inst;
logic [31:0] fd_imm;
logic [31:0] fd_data1;
logic [31:0] fd_data2;

//--- Execute Wires --- 
logic [31:0] ex_pc;
logic [31:0] ex_inst;
logic [31:0] ex_imm;
logic [31:0] ex_data1;
logic [31:0] ex_data2;
logic [31:0] mw_data1;
logic [31:0] raw_data1;
logic [31:0] raw_data2;
logic [31:0] ex_alu_a;
logic [31:0] ex_alu_b;
logic [31:0] ex_alu_out;
alu_op_t ex_alu_op;
logic [4:0]  ex_rd;
logic [4:0] ex_csr_state;
logic branch_taken;
logic breq_signal;
logic brlt_signal;
logic ex_a_sel;
logic ex_b_sel;

// --- Memory/Writeback Wires ---
logic [31:0] mw_pc;
logic [31:0] mw_inst;
logic [31:0] mw_alu_out;
logic [31:0] mw_data2;
logic [31:0] mw_mem_out;
logic [31:0] mw_ld_out;
logic [31:0] mw_wb_data;
logic [4:0]  mw_rd;
logic [3:0]  mw_we_mask;
logic        mw_mem_wen;
logic        mw_reg_wen;
logic [31:0] mw_imm;

logic fd_uses_idx1, fd_uses_idx2;
logic ex_is_load;
logic fd_ex_rd_idx1_dependence, fd_ex_rd_idx2_dependence;
logic fd_mw_rd_idx1_dependence, fd_mw_rd_idx2_dependence;
logic load_use_hazard;
logic fd_ex_stall;
logic ex_reg_wen;
logic [31:0] rf_data1, rf_data2;
logic [31:0] mw_forward_data;
logic [4:0] fd_rs1, fd_rs2;


logic [31:0] fd_pc_reg;
logic [31:0] fetch_pc;
logic [31:0] next_pc;


always_comb begin
  if (branch_taken) begin
    if (ex_inst[6:0] == OPC_JALR) begin
      next_pc = (ex_data1 + ex_imm) & 32'hffff_fffe; end//matching jalr to skip out on 0th bit bc we want even numbers
      else begin
      next_pc = ex_pc + ex_imm; end //going to where you branched ex_pc + immediate
  end else begin 
    next_pc = fetch_pc + 32'd4; //continueing the instructions
  end
end

always_ff @(posedge clk) begin
  if (reset) begin
    fetch_pc <= PC_RESET;
    fd_pc_reg <= PC_RESET;
  end else if (stall | load_use_hazard) begin  // stall if anything happens
    fetch_pc <= fetch_pc;
    fd_pc_reg <= fd_pc_reg;
  end else if (branch_taken) begin
    fetch_pc  <= next_pc;
    fd_pc_reg <= '0;   // we dont want the inst if we
  end
  else begin
    fetch_pc <= next_pc;
    fd_pc_reg  <= fetch_pc;
  end
end


  // === DMEM/IMEM LOGIC ===


  always_comb begin
    mw_mem_out = dcache_dout; //input 
    dcache_addr = mw_alu_out; // output, address going into the dmem
    dcache_din = mw_data2; //output, address needed being to write
    dcache_re = (mw_inst[6:0] == OPC_LOAD);//output, you only read memory if you a load!
    //icache_addr = fd_pc; //output, will always be feeding out pc_reg into that
    icache_addr = fetch_pc;
    icache_re = 1'b1; //always perform read of instruction
    dcache_we = mw_mem_wen ? mw_we_mask : 4'b0000;
    fd_inst = (branch_taken) == 1'b1 ? 32'h00000013 : icache_dout; //hazards mux, addi x0 x0 0 or inst
  end
  // === DMEM/IMEM LOGIC end ===
  // === WRITE BACK CONTROL ===


  always_comb begin
    mw_we_mask = 4'b0000;

    // --- WB SELECTION ---
    //mw_wb_sel
    case (mw_inst[6:0]) //opcode
      OPC_ARI_ITYPE, OPC_ARI_RTYPE, OPC_AUIPC, OPC_LUI: mw_wb_data = mw_alu_out;
      OPC_LOAD: mw_wb_data = mw_ld_out;
      OPC_JAL, OPC_JALR: mw_wb_data = mw_pc + 32'd4;
      //blank value, we dont care
      default: mw_wb_data = 32'b0;
    endcase
    // --- WB SELECTION end ---

    // --- LOAD TYPE SELECTION ---
    //if we are even a load instructi9on
    // "mw_ld_sel muz"
    if (mw_inst[6:0] == OPC_LOAD) begin 
      case (mw_inst[14:12]) //grab the func3
          FNC_LW : mw_ld_out = mw_mem_out                            ; //lw
          FNC_LH : mw_ld_out = {{16{mw_mem_out[15]}}, mw_mem_out[15:0]} ; //lh
          FNC_LB : mw_ld_out = {{24{mw_mem_out[7]}},  mw_mem_out[7:0]}  ; //lb
          FNC_LHU : mw_ld_out ={16'b0, mw_mem_out[15:0]}            ; //lhu
          FNC_LBU : mw_ld_out ={24'b0, mw_mem_out[7:0]}             ; //lbu
          default: mw_ld_out = mw_mem_out; 
      endcase
      end 
      //Else suite is here for latch issues. 
       else begin
          mw_ld_out = mw_mem_out; 
      end

    // --- LOAD TYPE SELECTION end ---

    // -- REG/MEM WRITE ENABLE ---
    //only write to the register if you are these instructions
    case (mw_inst[6:0])//opcode
      OPC_ARI_RTYPE, OPC_ARI_ITYPE, OPC_JAL, OPC_JALR, OPC_LOAD, OPC_AUIPC, OPC_LUI: begin  
        if (mw_inst[11:7] == '0) begin //rd
            mw_reg_wen = '0;
            mw_mem_wen = '0;
        end else begin 
            mw_reg_wen = '1;
            mw_mem_wen = '0;
        end //return register (rd)
      end 
      OPC_STORE: begin
        mw_reg_wen = '0;
        mw_mem_wen = '1;
        //mem_we_mask
        case (mw_inst[14:12])
            FNC_SB: begin 
              mw_we_mask = 4'b0001;
            end
            FNC_SH: begin
              mw_we_mask = 4'b0011;
            end 
            FNC_SW:  begin 
              mw_we_mask = 4'b1111; 
            end 
          endcase
      end 
      default: begin
        mw_reg_wen = '0;
        mw_mem_wen = '0; end
    endcase
  end 
  // -- REG WRITE ENABLE end---
  // === WRITE BACK CONTROL end ===
  // Implement your core here, then delete this comment


  // === IMMGEN MODULE ===
  IMMGEN immgen_modul (
      .inst(fd_inst),
      .fd_imm(fd_imm)
    );
  // === IMMGEN MODULE end ===


  // ===  REGISTER MODULE ===
  RegFile register_file (
    .read_idx1(fd_inst[19:15]), //input data 1
    .read_idx2(fd_inst[24:20]), //input data 2
    .write_data(mw_wb_data), //write data from MW
    .write_idx(mw_inst[11:7]), //this is the return addr from MW
    .reg_wen(mw_reg_wen), //write or not
    .clk(clk),
    .rst(reset),
    .read_data1(raw_data1), //output data 1
    .read_data2(raw_data2) //output data 
    );

  // === REGISTER MODULE end ===

  // ===  ALU MODULE ===
  ALUdec alu_decoder (
    .opcode(ex_inst[6:0]),
    .funct(ex_inst[14:12]),
    .add_rshift_type(ex_inst[30]), //intput
    .a_sel(ex_a_sel),
    .b_sel(ex_b_sel),
    .ALUop(ex_alu_op) //output
  );

  ALU alu (
    .A(ex_alu_a), //input
    .B(ex_alu_b), //input
    .ALUop(ex_alu_op), //input
    .Out(ex_alu_out) //output
  );

  // --- ALU MUXES ---
  always_comb begin
     ex_alu_a = (ex_a_sel == 1'b1) ? ex_pc : ex_data1;
     ex_alu_b = (ex_b_sel == 1'b1) ? ex_imm : ex_data2;

  // ===  ALU MODULE end ===

  // === BRANCH TAKEN LOGIC === 
     breq_signal = ex_data1 == ex_data2; 
    //unsigned == 1, signed = 0, comes from middle bit of func3
     brlt_signal = (ex_inst[12]) ? ($unsigned(ex_data1) < $unsigned(ex_data2)) :
                                  ($signed(ex_data1) < $signed(ex_data2));

     branch_taken =
      ((ex_inst[6:0] == OPC_JAL) | (ex_inst[6:0] == OPC_JALR) |
      ((ex_inst[6:0] == OPC_BRANCH) && 
      ((ex_inst[14:12] == FNC_BEQ && breq_signal)  |
      (ex_inst[14:12] == FNC_BNE  && ~breq_signal) |
      (ex_inst[14:12] == FNC_BLT  && brlt_signal)  |
      (ex_inst[14:12] == FNC_BGE  && ~brlt_signal) |
      (ex_inst[14:12] == FNC_BLTU && brlt_signal)  |
      (ex_inst[14:12] == FNC_BGEU && ~brlt_signal))));
  end
  // === BRANCH LOGIC end ===

   // ===  PIPELINE REGISTER WALLS ===
   // --- Fetch Decode / Execute Pipeline registers ---
always_ff @(posedge clk) begin
     if (reset) begin
          //reset out
          ex_pc <= '0;
          ex_data1 <= '0;
          ex_data2 <= '0;
          ex_imm <= '0;
          ex_inst <= '0;
 
        end 
        else if (stall) begin //For example, during a data hazard, we will want the contents of the stage begin decoded to stay the same while the contents the older instruction to finish writing back. 
          ex_pc <= ex_pc;
          ex_data1 <= ex_data1;
          ex_data2 <= ex_data2;
          ex_imm <= ex_imm;
          ex_inst <= ex_inst;
        end
        else begin
          ex_pc <= fd_pc_reg; //to be on time with the instructions, keep pc leveled for auipc / jals/ branches
          ex_data1 <= fd_data1;
          ex_data2 <= fd_data2;
          ex_imm <= fd_imm;
          ex_inst <= fd_inst;
        end
end 

// --- Execute / Memory Writeback Pipeline registers ---
always_ff @(posedge clk) begin
     if (reset) begin
          //reset out
          mw_pc <= '0;
          mw_alu_out <= '0;
          mw_data1 <= '0;
          mw_data2 <= '0;
          mw_inst  <= '0;
        end 
        else if (stall) begin //For example, during a data hazard, we will want the contents of the stage begin decoded to stay the same while the contents the older instruction to finish writing back. 
          mw_pc <= mw_pc;
          mw_alu_out <= mw_alu_out;
          mw_data1 <= mw_data1;
          mw_data2 <= mw_data2;
          mw_inst  <= mw_inst;
          mw_imm <= mw_imm;
        end
        else begin
          mw_pc <= ex_pc;
          mw_alu_out <= ex_alu_out;
          mw_data1 <= ex_data1;
          mw_data2 <= ex_data2;
          mw_inst  <= ex_inst;
          mw_imm <= ex_imm;
        end
end 

// === Pipeline Register Wall end ===


// === Data Hazard Detection and FORWARDING === 

// --Check if the instruction uses idx1 or idx2. -- 
always_comb begin
  fd_uses_idx1 = 1'b0;
  fd_uses_idx2 = 1'b0;

  ex_is_load = (ex_inst[6:0] == OPC_LOAD);

  unique case (fd_inst[6:0])
    OPC_ARI_RTYPE: begin
      fd_uses_idx1 = 1'b1;
      fd_uses_idx2 = 1'b1;

    end
    OPC_ARI_ITYPE: fd_uses_idx1 = 1'b1;
    OPC_LOAD: begin fd_uses_idx1 = 1'b1;
    end
    OPC_STORE: begin 
      fd_uses_idx1 = 1'b1;
      fd_uses_idx2 = 1'b1;
    end
    OPC_BRANCH: begin 
    fd_uses_idx1 = 1'b1;
    fd_uses_idx2 = 1'b1;
    end 

    OPC_JALR: fd_uses_idx1 = 1'b1;
    OPC_LUI: fd_uses_idx1 = 1'b0;
    OPC_AUIPC: fd_uses_idx1 = 1'b0;
    OPC_JAL: fd_uses_idx1 = 1'b0;
    OPC_CSR: fd_uses_idx1 = 1'b1;

    default: begin
    fd_uses_idx1 = 1'b0;
    fd_uses_idx2 = 1'b0;
    end
  endcase
end

  //--Hazard Detection--
  always_comb begin
    // - raw hazard detection-
    //the idx1 or idx2 of a new instruction depends on the destination data of the older instruction.
    //This assign statement sets the flag, to further narrow down what to forward, we will need 
    fd_ex_rd_idx1_dependence = (ex_inst[11:7] != 0) && ((fd_inst[19:15] == ex_inst[11:7]) && fd_uses_idx1);
    fd_ex_rd_idx2_dependence = (ex_inst[11:7] != 0) && (((fd_inst[24:20] == ex_inst[11:7]) && fd_uses_idx2));

    //These flags are useful for resolving the load use hazards
    fd_mw_rd_idx1_dependence = (mw_inst[11:7] != 0) && ((fd_inst[19:15] == mw_inst[11:7]) && fd_uses_idx1);
    fd_mw_rd_idx2_dependence = (mw_inst[11:7] != 0) && (((fd_inst[24:20] == mw_inst[11:7]) && fd_uses_idx2));

    // - Load Use Hazard -
    // In the case of a load use hazard, we would want to freeze the FD stage, while allowing the load instruction currently in the execute stage to propagate through the pipeline. The value is then computed after memory access in MEM_WB. 
    load_use_hazard = ex_is_load && (fd_ex_rd_idx1_dependence || fd_ex_rd_idx2_dependence); 
    end 
    // //******************replacement
    // load_use_hazard = (fd_inst[11:7] != 0) && ex_is_load && (fd_ex_rd_idx1_dependence || fd_ex_rd_idx2_dependence); 
    //  end
    //     //******************replacement
  //-- Forwarding logic --
  always_comb begin
    // fd_data1 forwarding
    if (fd_uses_idx1 && fd_ex_rd_idx1_dependence && !ex_is_load)
      fd_data1 = ex_alu_out;
    else if (fd_uses_idx1 && fd_mw_rd_idx1_dependence)
      fd_data1 = mw_wb_data;
    else
      fd_data1 = raw_data1;

    // fd_data2 forwarding
    if (fd_uses_idx2 && fd_ex_rd_idx2_dependence && !ex_is_load)
      fd_data2 = ex_alu_out;
    else if (fd_uses_idx2 && fd_mw_rd_idx2_dependence)
      fd_data2 = mw_wb_data;
    else
      fd_data2 = raw_data2;
  end
    //     //******************replacement
    // always_comb begin
    //   // - Simple FD/EXE Dependence Forwarding - 
    //   if ((fd_uses_idx1 && fd_ex_rd_idx1_dependence) && !(fd_uses_idx2 && fd_ex_rd_idx2_dependence)) begin 
    //   
    //     fd_data1 = ex_alu_out;
    //     //stall = 1;
    //   end else if (!(fd_uses_idx1 && fd_ex_rd_idx1_dependence) && (fd_uses_idx2 && fd_ex_rd_idx2_dependence)) begin
    //     //EXE: addi x1 x2 2
    //     //FD: add x3 x4 x1
    //     fd_data2 = ex_alu_out; 
    //     //stall = 1;
    //   end else if ((fd_uses_idx1 && fd_ex_rd_idx1_dependence) && (fd_uses_idx2 && fd_ex_rd_idx2_dependence)) begin  
    //     //EXE: addi x1 x2 2
    //     //FD: add x3 x1 x14
    //     fd_data1 = ex_alu_out; 
    //     fd_data2 = ex_alu_out; 
    //     //stall = 1;

    //     // - Load Use Raw hazard forwarding  -
    //     //***Our FD/EX register pipeline walls already internally checks for a load_use_hazard to insert a no op. 
    //     //These must stall at least one cycle. We can then check dependencies between FD and MW now.  
    // end else if (ex_is_load && (fd_uses_idx1 && fd_mw_rd_idx1_dependence) && !(fd_uses_idx2 &&  fd_mw_rd_idx2_dependence)) begin //replaced fd_ex_mw_idx2_dependence w/ fd_mw_rd_idx2_dependence
    //     //EXE: ld x1 0(x5)
    //     //FD: add x3 x4 x1
    //     fd_data1 = mw_mem_out;
    //     //stall = 1;
    // end else if (ex_is_load && !(fd_uses_idx1 && fd_mw_rd_idx1_dependence) && (fd_uses_idx2 && fd_mw_rd_idx2_dependence)) begin //replaced fd_ex_mw_idx2_dependence w/ fd_mw_rd_idx2_dependence
    //     //EXE: ld x1 0(x5)
    //     //FD: add x3 x4 x1
    //     fd_data2 = mw_mem_out;
    //     //stall = 1;
    // end
    // else if (ex_is_load && (fd_uses_idx1 && fd_mw_rd_idx1_dependence) && (fd_uses_idx2 && fd_mw_rd_idx2_dependence)) begin //replaced fd_ex_mw_idx2_dependence w/ fd_mw_rd_idx2_dependence
    //     //EXE: ld x1 0(x5)
    //     //FD: add x3 x1 x1
    //     fd_data1 = mw_mem_out;
    //     fd_data2 = mw_mem_out;
    //     //stall = 1; 
    // end
    // else begin
    //   fd_data1 = raw_data1; //According to emma yayyy
    //   fd_data2 = raw_data2; 
    // end 

    // end
    //   //******************replacement
    //=== Data Hazard Detection and FORWARDING end === 

    // ===CSR Logic===
  always_comb begin
    csr = '0;
    if ((mw_inst[6:0] == OPC_CSR) && (mw_inst[31:20] == CSR_TOHOST)) begin
      case (mw_inst[14:12]) //funct3
        FNC_RW: begin
          csr = mw_data1;
        end
        FNC_RWI: begin
          csr = {27'b0, mw_inst[19:15]}; //need to extend value
        end
        default: csr = '0;
      endcase
    end
  end

endmodule

