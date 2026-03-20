`default_nettype none

import opcode_pkg::*;

module IMMGENdec (
  input  logic [6:0] opcode,
  output logic [2:0] immgen_type;
);
  //opcode specifies the instruction type ie(I-type)
  //functt := funct3 --> narrow down type instructions ie(add/sub vs etc)
  always_comb begin
  case (opcode)
    //If opcode := R-Type Inst
    OPC_ARI_RTYPE: begin
      immgen_type = 3'b000; 
    end
    //end of Rtype

    //If opcode := I-Type Inst
    OPC_ARI_ITYPE: begin
        case (funct)
            // I*-TYPES
          if (funct == FNC_SLL || funct == FNC2_SRL || funct == FNC2_SRA) begin 
            immgen_type = 3'b010;
          end else begin 
            // I-TYPES
            immgen_type = 3'b001;
          end
        endcase
      end 
    
    //If opcode := I-Type Inst (LOAD)+ JALR
    OPC_LOAD: immgen_type = 3'b001; 
    OPC_JALR: immgen_type = 3'b001;
    //end of Itype

    //If opcode := S-Type Inst
    OPC_STORE: immgen_type = 3'b100; 

    //If opcode := B-Type Inst
    OPC_BRANCH: immgen_type = 3'b101; 

    //If opcode := J-Type Inst
    OPC_JAL:  immgen_type = 3'b111;

    //If opcode := U-Type Inst
    OPC_LUI:  immgen_type = 3'b110;
    OPC_AUIPC:  immgen_type = 3'b110;
    endcase
  end

endmodule
