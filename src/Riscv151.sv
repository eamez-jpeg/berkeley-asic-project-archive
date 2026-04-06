`default_nettype none

import const_pkg::*;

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
logic [31:0] ex_alu_a;
logic [31:0] ex_alu_b;
logic [31:0] ex_alu_out;
logic [3:0]  ex_alu_op;
logic [4:0]  ex_rd;
logic ex_a_sel;
logic ex_b_sel;

// --- Memory/Writeback Wires ---
logic [31:0] mw_pc;
logic [31:0] mw_inst;
logic [31:0] mw_alu_out;
logic [31:0] mw_rd2;
logic [31:0] mw_mem_out;
logic [31:0] mw_ld_out;
logic [31:0] mw_wb_data;
logic [4:0]  mw_rd;
logic [3:0]  mw_we_mask;
logic [2:0]  mw_ld_sel;
logic [1:0]  mw_wb_sel;
logic        mw_memrw;
logic        mw_reg_wen;


  // === DMEM/IMEM LOGIC ===
  assign mw_mem_out = dcache_dout; //input 
  assign dcache_addr = mw_alu_out; // output, address going into the dmem
  assign dcache_din = mw_rd2; //output, address needed being to write
  assign dcache_re = ~mw_memrw;//output, if we will read or write,output, read = 0, write = 1
  assign icache_addr = fd_pc; //output, will always be feeding out pc_reg into that
  assign icache_re = 1'b1; //always perform read of instruction
  assign fd_inst = (branch_taken | hazard_flag) == 1'b1 ? 32'h00000013 : icache_dout; //hazards mux, addi x0 x0 0 or inst
  // === DMEM/IMEM LOGIC end ===


  // Implement your core here, then delete this comment




  // === IMMGEN MODULE ===
  IMMGEN immgen_modul (
      .inst(fd_inst),
      .fd_imm(fd_imm)
    );
  // === IMMGEN MODULE end ===


  // ===  ALU MODULE ===
  ALUdec alu_decoder (
    .inst(ex_inst), //input
    .add_rshift_type(ex_inst[5]), //intput
    .ALUop(ex_alu_op) //output
  );

  ALU alu (
    .A(ex_alu_a), //input
    .B(ex_alu_b), //input
    .ALUop(ex_alu_op), //input
    .Out(ex_alu_out) //output
  );

  // --- ALU MUXES ---
  assign ex_alu_a = (ex_a_sel == 1'b1) ? ex_pc : ex_data1;
  assign ex_alu_b = (ex_b_sel == 1'b1) ? ex_imm : ex_data2;

  // ===  ALU MODULE end ===


  // ===  REGISTER MODULE ===
  RegFile register_file (
    .read_idx1(fd_inst[19:15]), //input data 1
    .read_idx2(fd_inst[24:20]), //input data 2
    .write_data(mw_wb_data), //write data from MW
    .write_idx(mw_inst[11:7]), //this is the return addr from MW
    .reg_wen(mw_reg_wen), //write or not
    .clk(clk),
    .rst(reset),
    .read_data1(fd_data1), //output data 1
    .read_data2(fd_data2) //output data 
  // --- REGISTER MODULE ---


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
        else if (!fb_ex_write) begin //For example, during a data hazard, we will want the contents of the stage begin decoded to stay the same while the contents the older instruction to finish writing back. 
          ex_pc <= ex_pc;
          ex_data1 <= ex_data1;
          ex_data2 <= ex_data2;
          ex_imm <= ex_imm;
          ex_inst <= ex_inst;
        end
        else begin
          ex_pc <= fd_pc;
          ex_data1 <= fd_data1;
          ex_data2 <= fd_data2;
          ex_imm <= fd_imm;
          ex_inst <= fd_inst;
        end
end 

// --- Execute / Memory writeback Pipeline registers ---
always_ff @(posedge clk) begin
     if (reset) begin
          //reset out
          mw_pc <= '0;
          mw_alu_out <= '0;
          mw_data2 <= '0;
          mw_csr_state <= '0;
          mw_inst  <= '0;
 
        end 
        else if (!ex_mem_wb_write) begin //For example, during a data hazard, we will want the contents of the stage begin decoded to stay the same while the contents the older instruction to finish writing back. 
          mw_pc <= mw_pc;
          mw_alu_out <= mw_alu_out;
          mw_data2 <= mw_data2;
          mw_csr_state <= mw_csr_state;
          mw_inst  <= mw_inst;
        end
        else begin
          mw_pc <= ex_pc;
          mw_alu_out <= ex_alu_out;
          mw_data2 <= ex_data2;
          mw_csr_state <= ex_csr_state;
          mw_inst  <= ex_inst;
        end
end 

// === Data Hazard Detection and FORWARDING === 
always_comb begin
  unique case (fd_inst[6:0])
    OPC_RTYPE: begin
      fd_uses_idx1 = 1'b1;
      OPC_RTYPE:  fd_uses_idx2 = 1'b1;

    end
    OPC_ITYPE: fd_uses_idx1 = 1'b1;
    OPC_LOAD: begin fd_uses_idx1 = 1'b1;
    ex_is_load = 1'b1; //This is useful for telling if the current instructon is a load, which is required for load use hazards.
    end
    OPC_STORE: begin 
      fd_uses_idx1 = 1'b1;
      fd_uses_idx2 = 1'b1;
    end
    OPC_BRANCH: begin fd_uses_idx1 = 1'b1;
    OPC_BRANCH: fd_uses_idx2 = 1'b1;
    end 
    OPC_JALR: fd_uses_idx1 = 1'b1;

    OPC_LUI: fd_uses_idx1 = 1'b0;
    OPC_AUIPC: fd_uses_idx1 = 1'b0;
    OPC_JAL: fd_uses_idx1 = 1'b0;

    default: begin fd_uses_idx1 = 1'b0;
    fd_uses_idx2 = 1'b0;
    end
  endcase
end

//--Hazard flag signals--

// - raw hazard detection-
//the idx1 or idx2 of a new instruction depends on the destination data of the older instruction.
//This assign statement sets the flag, to further narrow down what to forward, we will need 

//TODO: we need to make sure that the ex instruction acctually writes to rd so it isnt a false flag. Need to fix flags. 
assign rd_idx1_dependence = ((fd_inst[19:15] == ex_inst[11:7]) && fd_uses_idx1);
assign rd_idx2_dependence = (((fd_inst[24:20] == ex_inst[11:7]) && fd_uses_idx2));


//assign = fd_inst[11:7] != 0; //We cannot write to the x0 register.

// - Load Use Hazard -
// In the case of a load use hazard, we would want to freeze the FD stage, while allowing the load instruction currently in the execute stage to propagate through the pipeline. The value is then computed after memory access in MEM_WB. 
  //NOT USING: assign load_use_hazards = (ex_is_load && rd_idx1_dependence) || rd_idx2_dependence; 

  //--Forwarding logic signals--
  always_comb begin
  //make sure the instruction is a type to use that register index then check to see if the dependency actually exists my comparing the bits

    // - Simple FD/EXE Dependence Hazards - 
    if (fd_uses_idx1 && rd_idx1_dependence) begin 
      //EXE: addi x1 x2 2
      //FD: add x3 x1 x4
      fd_data1 = ex_alu_out;
    end else if (fd_uses_idx2 && rd_idx2_dependence) begin
      //EXE: addi x1 x2 2
      //FD: add x3 x4 x1
      fd_data2 = ex_alu_out; 
    end else if ((fd_uses_idx1 && rd_idx1_dependence) && (fd_uses_idx2 && rd_idx2_dependence)) begin
      //EXE: addi x1 x2 2
      //FD: add x3 x1 x1
      fd_data2 = ex_alu_out; 

      // - Load Use Raw hazards - 
    end else if (ex_is_load && fd_uses_idx1 && rd_idx1_dependence) begin
      //EXE: ld x1 0(x5)
      //FD: add x3 x1 x4
      //TODO: We must stall, then when the load is in MW, we can forward the value. 
      fd_data1 = mw_mem_out; //
  end else if (ex_is_load && fd_uses_idx2 && rd_idx2_dependence) begin
      //EXE: ld x1 0(x5)
      //FD: add x3 x4 x1
      //TODO: We must stall, then when the load is in MW, we can forward the value. 
      fd_data2 = mw_mem_out; 
  end
  else if (ex_is_load && (fd_uses_idx1 && rd_idx1_dependence) && (fd_uses_idx2 && rd_idx2_dependence)) begin
      //EXE: ld x1 0(x5)
      //FD: add x3 x1 x1
      //TODO: We must stall, then when the load is in MW, we can forward the value. 
      fd_data2 = mw_mem_out;
      wait 
      
  end
  end


  //addi x2 x3 1
  //sub x4 x2 x2 


);
endmodule

