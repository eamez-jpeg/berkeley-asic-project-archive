`default_nettype none

import opcode_pkg::*;

module IMMGENsv (
  input logic [31:0] inst,
  output logic [31:0] fd_imm
);


always_comb begin
    case (inst[6:0])  //opcode
    OPC_ARI_ITYPE: begin
            //I*-TYPES
          if (inst[14:12] == FNC_SLL || 
              inst[14:12] == FNC2_SRL ||
              inst[14:12] == FNC2_SRA) begin 
              imm_out = {{27{1'b0}}, inst[24:20]};
          end else begin 
            // I-TYPES
              imm_out = {20{inst[31]}, inst[31:20]};
          end
      end 
    //I-TYPES
    OPC_JALR, OPC_LOAD: imm_out = {{20{inst[31]}}, inst[31:20]};
    //B-TYPES
    OPC_BRANCH: imm_out = {{19{inst[31]}}, inst[31], inst[7], inst[30:25], inst[11:8], 1'b0};
    //J-TYPES
    OPC_JAL: imm_out = {11{inst[31]}}, {inst[31], inst[19:12],inst[20], inst[30:21], 1'b0};
    //U-TYPES
    OPC_AUIPC, OPC_LUI: imm_out = {{inst[31:12]}, 12'b0};
    //S-TYPES
    OPC_STORE: imm_out = {{20{inst[31]}}, {inst[31:25],inst[11:7]}};
    //CSR-TYPES
    OPC_CSR: imm_out = {27'b0, inst[19:15]};
    default: imm_out = 32'b0; 
    endcase
end 

endmodule