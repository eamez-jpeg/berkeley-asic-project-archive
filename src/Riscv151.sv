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
logic [31:0] ex_alu_a;
logic [31:0] ex_alu_b;
logic [31:0] ex_alu_out;
logic [3:0]  ex_alu_op;
logic [4:0]  ex_rd;
logic branch_taken;
logic breq_signal;
logic brlt_signal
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


  // === WRITE BACK CONTROL ===

  always_comb begin

  // --- WB SELECTION ---
  assign mw_wb_data = 
    mw_wb_sel == 2'b00 ? mw_ld_out : //
    mw_wb_sel == 2'b01 ? ex_alu_out :
    mw_wb_sel == 2'b10 ? mw_pc : mw_ld_out;
  
  case (mw_inst[6:0]) //opcode
    OPC_ARI_ITYPE, OPC_ARI_RTYPE, OPC_AUIPC: mw_wb_sel = 2'b01;
    OPC_LOAD: mw_wb_sel = 2'b00;
    OPC_JAL: OPC_JALR: mw_wb_sel = 2'b10;
    default: mw_wb_sel = 2'b11;
  endcase
  // --- WB SELECTION end ---

  // --- LOAD TYPE SELECTION ---
  //if we are even a load instructi9on
  if (mw_inst[6:0] == OPC_LOAD) begin 
    case (mw_inst[14:12]) //grab the func3
        FNC_LW : mw_ld_sel = mw_mem_out                            ; //lw
        FNC_LH : mw_ld_sel = {{16{mw_mem_out[15]}}, mw_mem_out[15:0]} ; //lh
        FNC_LB : mw_ld_sel = {{24{mw_mem_out[7]}},  mw_mem_out[7:0]}  ; //lb
        FNC_LHU : mw_ld_sel ={16'b0, mw_mem_out[15:0]}            ; //lhu
        FNC_LBU : mw_ld_sel ={24'b0, mw_mem_out[7:0]}             ; //lbu
        default: mw_ld_sel = mw_mem_out; 
    endcase
    end
  // --- LOAD TYPE SELECTION end ---


  // -- REG WRITE ENABLE ---
  //only write to the register if you are these instructions
  case (mw_inst[6:0])//opcode
    OPC_ARI_RTYPE, OPC_ARI_ITYPE, OPC_JAL, OPC_JALR, OPC_LOAD, OPC_AUIPC: begin  
      if (mw_inst[11:7] == '0) begin
          mw_reg_wen = '0;
      end else begin 
          mw_reg_wen = '1;
      end //return register (rd)
    end 
    default: mw_reg_wen = '0;
  endcase
  // -- REG WRITE ENABLE end---
  end 
  // === WRITE BACK LOGIC end ===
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
    .read_data1(fd_data1), //output data 1
    .read_data2(fd_data2) //output data 
    );

  // === REGISTER MODULE end ===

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

  // === BRANCH TAKEN LOGIC === 

    assign breq_signal = ex_data1 == exdata2; 
    //unsigned == 1, signed = 0, comes from middle bit of func3
    assign brlt = (ex_inst[12]) ? ($unsigned(ex_data1) < $unsigned(ex_data2)) :
                                  ($signed(ex_data1) < $signed(ex_data2));

    assign branch_taken =
      ((ex_inst[6:0] == OPC_JAL) | (ex_inst[6:0] == OPC_JALR) |
      ((ex_inst[6:0] == OPC_BRANCH) && 
      ((ex_inst[14:12] == FNC_BEQ && breq_signal)  |
      (ex_inst[14:12] == FNC_BNE  && ~breq_signal) |
      (ex_inst[14:12] == FNC_BLT  && brlt_signal)  |
      (ex_inst[14:12] == FNC_BGE  && ~brlt_signal) |
      (ex_inst[14:12] == FNC_BLTU && brlt_signal)  |
      (ex_inst[14:12] == FNC_BGEU && ~brlt_signal))));
  // === BRANCH LOGIC end ===


endmodule
