`default_nettype none

import opcode_pkg::*;

module IMMGEN (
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
              fd_imm = {{27{1'b0}}, inst[24:20]};
          end else begin 
            // I-TYPES
              fd_imm = {{20{inst[31]}}, inst[31:20]};
          end
      end 
    //I-TYPES
    OPC_JALR, OPC_LOAD: fd_imm = {{20{inst[31]}}, inst[31:20]};
    //B-TYPES
    OPC_BRANCH: fd_imm = {{19{inst[31]}}, {inst[31], inst[7], inst[30:25], inst[11:8], 1'b0}};
    //J-TYPES
    OPC_JAL: fd_imm = {{11{inst[31]}}, {inst[31], inst[19:12],inst[20], inst[30:21], 1'b0}};
    //U-TYPES
    OPC_AUIPC, OPC_LUI: fd_imm = {{inst[31:12]}, 12'b0};
    //S-TYPES
    OPC_STORE: fd_imm = {{20{inst[31]}}, {inst[31:25],inst[11:7]}};
    //CSR-TYPES
    OPC_CSR: fd_imm = {27'b0, inst[19:15]};
    default: fd_imm = 32'b0; 
    endcase
end 

endmodule