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


// --- Fetch Wires --- 
logic [31:0] fe_pc;
logic [31:0] next_pc;
logic kill;
//--- Execute Wires --- 
logic [31:0] dx_pc;
logic [31:0] dx_inst;
logic [31:0] dx_imm;
logic [31:0] dx_data2;
logic [31:0] dx_data1;
logic [31:0] raw_data1;
logic [31:0] raw_data2;
logic [31:0] dx_alu_a;
logic [31:0] dx_alu_b;
logic [31:0] dx_alu_out;
alu_op_t dx_alu_op;
logic [4:0]  dx_rd;
logic branch_taken;
logic breq_signal;
logic brlt_signal;
logic dx_a_sel;
logic dx_b_sel;
logic [3:0]  dx_we_mask;
logic dx_mem_wen;

// --- Memory/Writeback Wires ---
logic [31:0] mw_data1;
logic [31:0] mw_data2;
logic [31:0] mw_pc;
logic [31:0] mw_inst;
logic [31:0] mw_alu_out;
logic [31:0] mw_mem_out;
logic [31:0] mw_ld_out;
logic [31:0] mw_wb_data;
logic [4:0]  mw_rd;
logic        mw_reg_wen;
logic [31:0] mw_imm;

//logic dx_is_load;
//logic load_use_hazard;


logic dx_uses_idx1;
logic dx_uses_idx2;
logic dx_mw_rd_idx1_dependence;
logic dx_mw_rd_idx2_dependence;





always_comb begin 
  if (branch_taken) begin //In the ID/EXE stage
    if (dx_inst[6:0] == OPC_JALR) begin
      next_pc = (dx_data1 + dx_imm) & 32'hffff_fffe; end//matching jalr to skip out on 0th bit bc we want even numbers
      else begin
      next_pc = dx_alu_out; end //going to where you branched dx_pc + immediate
  end else begin
    next_pc = fe_pc + 32'd4; //continueing the instructions
  end
end


  // === DMEM/IMEM LOGIC ===


  always_comb begin
    mw_mem_out = dcache_dout;
    dcache_addr = dx_alu_out; // output, address going into the dmem
    //dcache_din = mw_data2; //output, address needed being to write
    //dcache_re = dx_mem_re;//output, you only read memory if you a load!
    //icache_addr = dx_pc; //output, will always be feeding out pc_reg into that
    icache_addr = fe_pc;
    icache_re = ~stall; //always perform read of instruction //TODO: ONLY HIGH WHEN NOT STALLED. STALLS ARE WHEN CACHE IS BUSY 
    dcache_we = (dx_mem_wen  && !kill && !stall) ? dx_we_mask : 4'b0000; //hazards mux, addi x0 x0 0 or inst //TODO Is it better to flush through the pipeline 
    case (dx_inst[14:12])
      FNC_SB: dcache_din = {4{dx_data2[7:0]}}; //TODO LOOK BACK 
      FNC_SH: dcache_din = {2{dx_data2[15:0]}};
      default: dcache_din = dx_data2;
    endcase
  end

assign dcache_re = (dx_inst[6:0] == OPC_LOAD) && !kill && !stall;

always_comb begin
      case (mw_inst[6:0]) //opcode
      OPC_ARI_ITYPE, OPC_ARI_RTYPE, OPC_AUIPC, OPC_LUI: mw_wb_data = mw_alu_out;
      OPC_LOAD: mw_wb_data = mw_ld_out;
      OPC_JAL, OPC_JALR: mw_wb_data = mw_pc + 32'd4;
      //blank value, we dont care
      default: mw_wb_data = 32'b0;
    endcase
    // --- WB SELECTION end ---
end

  // === DMEM/IMEM LOGIC end ===
  // === WRITE BACK CONTROL ===
  always_comb begin
    dx_we_mask = 4'b0000;
    dx_mem_wen = 1'b0;
    dx_inst = (kill) == 1'b1 ? 32'h00000013 : icache_dout;
    // --- WB SELECTION ---
    //mw_wb_sel
    // --- LOAD TYPE SELECTION ---
    //if we are even a load instructi9on
    // "mw_ld_sel muz"
   if (mw_inst[6:0] == OPC_LOAD) begin 
      case (mw_inst[14:12]) //grab the func3
          FNC_LW : mw_ld_out = mw_mem_out;  //lw
          FNC_LH : begin 
            case(mw_alu_out[1]) //Byte offset from the first two bits
            1'b0: mw_ld_out = {{16{mw_mem_out[15]}}, mw_mem_out[15:0]} ; //lh
            1'b1: mw_ld_out = {{16{mw_mem_out[31]}}, mw_mem_out[31:16]} ; //lh 
            endcase
          end
          FNC_LB : begin
            case(mw_alu_out[1:0]) //Byte offset from the first two bits
            2'b00: mw_ld_out = {{24{mw_mem_out[7]}},  mw_mem_out[7:0]};//lb bytes 00
            2'b01: mw_ld_out = {{24{mw_mem_out[15]}},  mw_mem_out[15:8]};//lb bytes 
            2'b10: mw_ld_out = {{24{mw_mem_out[23]}},  mw_mem_out[23:16]};//lb bytes  
            2'b11: mw_ld_out = {{24{mw_mem_out[31]}},  mw_mem_out[31:24]};//lb bytes  
            endcase
          end
          FNC_LHU : begin case (mw_alu_out[1]) //Byte offset from the first two bits
            1'b0: mw_ld_out = {16'b0, mw_mem_out[15:0]}            ; //lhu
            1'b1: mw_ld_out = {16'b0, mw_mem_out[31:16]}            ; //lhu
          endcase
          end
          FNC_LBU : begin case (mw_alu_out[1:0]) //Byte offset from the first two bits
            2'b00: mw_ld_out ={24'b0, mw_mem_out[7:0]}             ; //lbu
            2'b01: mw_ld_out ={24'b0, mw_mem_out[15:8]}             ; //lbu
            2'b10: mw_ld_out = {24'b0, mw_mem_out[23:16]}             ; //lbu
            2'b11: mw_ld_out = {24'b0, mw_mem_out[31:24]}             ; //lbu
            endcase
          end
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
    case (dx_inst[6:0])//opcode
      OPC_ARI_RTYPE, OPC_ARI_ITYPE, OPC_JAL, OPC_JALR, OPC_LOAD, OPC_AUIPC, OPC_LUI: begin  
        if (dx_inst[11:7] == 1'b0) begin //rd
            dx_mem_wen = 1'b0;
        end else begin 
            dx_mem_wen = 1'b0;
        end //return register (rd)
      end 
      OPC_STORE: begin
        dx_mem_wen = 1'b1;
        //mem_we_mask
        case (dx_inst[14:12])
            FNC_SB: begin 
              case(dx_alu_out[1:0]) 
                2'b00: dx_we_mask = 4'b0001;
                2'b01: dx_we_mask = 4'b0010;
                2'b10: dx_we_mask = 4'b0100;
                2'b11: dx_we_mask = 4'b1000;
              endcase
            end
            FNC_SH: begin
              case(dx_alu_out[1])
                1'b0: dx_we_mask = 4'b0011;
                1'b1: dx_we_mask = 4'b1100;
              endcase
            end 
            FNC_SW:  begin 
              dx_we_mask = 4'b1111; 
            end 
            default: dx_we_mask = 4'b0000;
          endcase
      end
      default: begin
        dx_mem_wen = 1'b0; end
    endcase
    //ASSERTION: write enable mask should have the appropriate number of ones based on if it is a SW, SH, SB




   case (mw_inst[6:0]) //opcode
      OPC_ARI_RTYPE, OPC_ARI_ITYPE, OPC_JAL, OPC_JALR, OPC_LOAD, OPC_AUIPC, OPC_LUI: begin  
        if (mw_inst[11:7] == '0) begin //rd
            mw_reg_wen = '0;
        end else begin 
            mw_reg_wen = '1;
        end //return register (rd)
      end 
      OPC_STORE: begin
        mw_reg_wen = '0;
        //mem_we_mask
      end 
      default: begin
        mw_reg_wen = '0;
        end
    endcase 
    end 
  // -- REG WRITE ENABLE end---
  // === WRITE BACK CONTROL end ===
  // Implement your core here, then delete this comment

  // valid_save_mask_SB: assert property (@(posedge clk) disable iff (!reset) !((dx_inst[6:0] == OPC_STORE) && (dx_inst[14:12] == FNC_SB)) || $countones(dx_we_mask) == 1) else $error ("Write Mask should have 1 amount of ones.", dx_we_mask);
  // valid_save_mask_SH: assert property (@(posedge clk) disable iff (!reset) !((dx_inst[6:0] == OPC_STORE) && (dx_inst[14:12] == FNC_SH)) || $countones(dx_we_mask) == 2) else $error ("Write Mask should have 2 amount of ones.", dx_we_mask);
  // valid_save_mask_SW: assert property (@(posedge clk) disable iff (!reset) !((dx_inst[6:0] == OPC_STORE) && (dx_inst[14:12] == FNC_SW)) || $countones(dx_we_mask) == 4) else $error ("Write Mask should have 4 amount of ones.", dx_we_mask);

  // //valid_save_mask_LB: assert property (@(posedge clk) disable iff (!reset) !((dx_inst[6:0] == OPC_LOAD) && (dx_inst[14:12] == FNC_LB)) || (mw_ld_out[31:8] == 24'h000000 || mw_ld_out[31:8] == 24'hFFFFFF)) else $error ("Top 24 bits are not all 0 or 1");
  // valid_save_mask_LH: assert property (@(posedge clk) disable iff (!reset) !((dx_inst[6:0] == OPC_LOAD) && (dx_inst[14:12] == FNC_LH)) || (mw_ld_out[31:16] == 16'h0000 || mw_ld_out[31:16] == 16'hFFFF)) else $error ("Top 16 bits are not all 0 or 1");

  // === IMMGEN MODULE ===
  IMMGEN immgen_modul (
      .inst(dx_inst),
      .fd_imm(dx_imm)
    );
  // === IMMGEN MODULE end ===


  // ===  REGISTER MODULE ===
  RegFile register_file (
    .read_idx1(dx_inst[19:15]), //input data 1
    .read_idx2(dx_inst[24:20]), //input data 2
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
    .opcode(dx_inst[6:0]),
    .funct(dx_inst[14:12]),
    .add_rshift_type(dx_inst[30]), //intput
    .a_sel(dx_a_sel),
    .b_sel(dx_b_sel),
    .ALUop(dx_alu_op) //output
  );

  ALU alu (
    .A(dx_alu_a), //input
    .B(dx_alu_b), //input
    .ALUop(dx_alu_op), //input
    .Out(dx_alu_out) //output
  );

  // --- ALU MUXES ---
  always_comb begin
     dx_alu_a = (dx_a_sel == 1'b1) ? dx_pc : dx_data1;
     dx_alu_b = (dx_b_sel == 1'b1) ? dx_imm : dx_data2;

  // ===  ALU MODULE end ===

  // === BRANCH TAKEN LOGIC === 
     breq_signal = dx_data1 == dx_data2;
    //unsigned == 1, signed = 0, comes from middle bit of func3
     brlt_signal = (dx_inst[13]) ? ($unsigned(dx_data1) < $unsigned(dx_data2)) :
                                  ($signed(dx_data1) < $signed(dx_data2));

     branch_taken =
      ((dx_inst[6:0] == OPC_JAL) | (dx_inst[6:0] == OPC_JALR) |
      ((dx_inst[6:0] == OPC_BRANCH) && 
      ((dx_inst[14:12] == FNC_BLTU && brlt_signal ) |
      (dx_inst[14:12] == FNC_BGEU  && ~brlt_signal) |
      (dx_inst[14:12] == FNC_BEQ && breq_signal)  |
      (dx_inst[14:12] == FNC_BNE  && ~breq_signal) |
      (dx_inst[14:12] == FNC_BLT  && brlt_signal)  |
      (dx_inst[14:12] == FNC_BGE  && ~brlt_signal))));
  end
  // === BRANCH LOGIC end ===

   // ===  PIPELINE REGISTER WALLS ===
   // --- Fetch / Decodx_Execute Pipeline registers ---


always_ff @(posedge clk) begin
  // --- Fetch / Decode_Execute Pipeline registers---
     if (reset) begin
          //want the fetch pc to be RESET
          fe_pc <= PC_RESET;
          //pc <= PC_RESET;
          dx_pc <= PC_RESET;
          kill <= 1'b0; 
        end 
        else if (stall) begin 
          fe_pc <= fe_pc; //For example, during a data hazard, we will want the contents of the stage begin decoded to stay the same while the contents the older instruction to finish writing back. 
          //pc <= pc;
          dx_pc <= dx_pc;
          kill <= kill; 

        end
        // else if (branch_taken) begin
        //   //dx_inst = (branch_taken) == 1'b1 ? 32'h00000013 : icache_dout; //hazards mux, addi x0 x0 0 or inst
        //   fe_pc <= next_pc; 
        //   dx_pc <= 1'b0;
        //   kill <= branch_taken; 
        //end 
        // else if (load_use_hazard) begin
        //   fe_pc <= fe_pc;
        //   pc <= pc;
        //   dx_pc <= pc;
        // end
        else begin
          fe_pc <= next_pc;
          dx_pc <= fe_pc; 
          kill <= branch_taken; 
        
        end
end 

//ASSERTION: reset should make PC counter PC_RESET VALUE
pc_reset: assert property (@(posedge clk) reset |=> (fe_pc == PC_RESET))
 else $error("reset does not force fe_pc = PC_RESET");


// --- Decode_Execute / Memory Writeback Pipeline registers ---
always_ff @(posedge clk) begin
     if (reset) begin
          //reset out
          mw_pc <= 32'b0;
          mw_alu_out <= 32'b0;
          mw_data1 <= 32'b0;
          mw_data2 <= 32'b0;
          mw_inst  <= 32'h00000013;
          mw_imm <= 32'b0;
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
          mw_pc <= dx_pc;
          mw_alu_out <= dx_alu_out;
          mw_data1 <= dx_data1;
          mw_data2 <= dx_data2;
          mw_inst  <= dx_inst;
          mw_imm <= dx_imm;
        end
end 

// === Pipeline Register Wall end ===


// === Data Hazard Detection and FORWARDING === 

// --Check if the instruction uses idx1 or idx2. -- 
always_comb begin
  dx_uses_idx1 = 1'b0;
  dx_uses_idx2 = 1'b0;

 // dx_is_load = (dx_inst[6:0] == OPC_LOAD);

  unique case (dx_inst[6:0])
    OPC_ARI_RTYPE: begin
      dx_uses_idx1 = 1'b1;
      dx_uses_idx2 = 1'b1;

    end
    OPC_ARI_ITYPE: dx_uses_idx1 = 1'b1;
    OPC_LOAD: begin dx_uses_idx1 = 1'b1;
    end
    OPC_STORE: begin 
      dx_uses_idx1 = 1'b1;
      dx_uses_idx2 = 1'b1;
    end
    OPC_BRANCH: begin 
      dx_uses_idx1 = 1'b1;
      dx_uses_idx2 = 1'b1;
    end 

    OPC_JALR: dx_uses_idx1 = 1'b1;
    OPC_LUI: dx_uses_idx1 = 1'b0;
    OPC_AUIPC: dx_uses_idx1 = 1'b0;
    OPC_JAL: dx_uses_idx1 = 1'b0;
    OPC_CSR: dx_uses_idx1 = 1'b1;

    default: begin
    dx_uses_idx1 = 1'b0;
    dx_uses_idx2 = 1'b0;
    end
  endcase
end

  //--Hazard Detection--
  always_comb begin
    // - raw hazard detection-
    //the idx1 or idx2 of a new instruction depends on the destination data of the older instruction.g
    //These flags are useful for resolving the load use hazards
    dx_mw_rd_idx1_dependence = mw_reg_wen && (mw_inst[11:7] != 5'd0) && ((dx_inst[19:15] == mw_inst[11:7]) && dx_uses_idx1);
    dx_mw_rd_idx2_dependence = mw_reg_wen && (mw_inst[11:7] != 5'd0) && (((dx_inst[24:20] == mw_inst[11:7]) && dx_uses_idx2));

 //   load_use_hazard = (mw_inst[6:0] == OPC_LOAD) && 
 //                 ((dx_mw_rd_idx1_dependence || dx_mw_rd_idx2_dependence));

    end 
  //-- Forwarding logic --
  always_comb begin
    // dx_data1 forwarding
    if (dx_uses_idx1 && dx_mw_rd_idx1_dependence)
      dx_data1 = mw_wb_data;
    else
      dx_data1 = raw_data1;

    // dx_data2 forwarding
    if (dx_uses_idx2 && dx_mw_rd_idx2_dependence)
      dx_data2 = mw_wb_data;
    else
      dx_data2 = raw_data2;

  end

    //=== Data Hazard Detection and FORWARDING end === 

    // === CSR Logic ===
  always_comb begin
    csr = 1'b0;
    if ((mw_inst[6:0] == OPC_CSR) && (mw_inst[31:20] == CSR_TOHOST)) begin
      case (mw_inst[14:12]) //funct3git
        FNC_RW: begin
          csr = mw_data1;
        end
        FNC_RWI: begin
          csr = {27'b0, mw_inst[19:15]}; //need to extend value
        end
        default: csr = 1'b0;
      endcase
    end
  end


endmodule

`default_nettype wire