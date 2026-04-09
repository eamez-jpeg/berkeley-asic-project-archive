`default_nettype none

// Module: ALUdec
// Desc:   Sets the ALU operation
// Inputs:
//   opcode          : instruction opcode
//   funct           : funct3 field (for R-type / I-type instructions)
//   add_rshift_type : distinguishes ADD vs SUB, or SRL vs SRA
// Outputs:
//   ALUop           : selects the ALU operation

import opcode_pkg::*;
import alu_op_pkg::*;

module ALUdec (
  input  logic [31:0] inst,
  // input  logic [6:0] opcode,
  // input logic [2:0] funct,
  input  logic add_rshift_type,
  output logic a_sel,
  output logic b_sel,
  output alu_op_t    ALUop
);
  // Implement your ALU decoder here, then delete this comment
  //opcode specifies the instruction type ie(I-type)
  //functt := funct3 --> narrow down type instructions ie(add/sub vs etc)
  //add_rshift_type := funct7 --> more narrow ie(chose between and OR sub)
 
  //inst[14:12] this is func3

  always_comb begin

  case (inst[6:0]) //opcode
    //If opcode := R-Type Inst
    OPC_ARI_RTYPE: begin
      a_sel = '0;
      b_sel = '0;
      case (inst[14:12])
          FNC_ADD_SUB: begin
            if (add_rshift_type == FNC2_ADD) begin
              ALUop = ALU_ADD;
            end else if (add_rshift_type == FNC2_SUB) begin
              ALUop = ALU_SUB;
            end
          end

          FNC_SRL_SRA: begin
            if (add_rshift_type == FNC2_SRL) begin
                ALUop = ALU_SRL;
              end else if (add_rshift_type == FNC2_SRA) begin
                ALUop = ALU_SRA;
              end 
            end 
          FNC_SLL: ALUop = ALU_SLL;
          FNC_SLT: ALUop = ALU_SLT;
          FNC_SLTU: ALUop = ALU_SLTU;
          FNC_XOR: ALUop = ALU_XOR;
          FNC_OR: ALUop = ALU_OR;
          FNC_AND: ALUop = ALU_AND;
        //End funct3
      endcase
    end
    //end of Rtype

    //If opcode := I-Type Inst
    OPC_ARI_ITYPE: begin
      a_sel = '0;
      b_sel = '1;
        case (inst[14:12])
          FNC_ADD_SUB: ALUop = ALU_ADD;
          FNC_SRL_SRA: begin 
            if (add_rshift_type == FNC2_SRL) begin
              ALUop = ALU_SRL;
            end else if (add_rshift_type == FNC2_SRA) begin
              ALUop = ALU_SRA;
            end 
          end
          FNC_SLL: ALUop = ALU_SLL;
          FNC_SLT: ALUop = ALU_SLT;
          FNC_SLTU: ALUop = ALU_SLTU;
          FNC_XOR: ALUop = ALU_XOR;
          FNC_OR: ALUop = ALU_OR;
          FNC_AND: ALUop = ALU_AND;
        endcase
      end //End funct3


    //If opcode := S-Type Inst
    OPC_STORE: begin
      a_sel = '0;
      b_sel = '1;

      case (inst[14:12])
          FNC_SB: ALUop = ALU_ADD;
          FNC_SH: ALUop = ALU_ADD;
          FNC_SW: ALUop = ALU_ADD;//End if funct3 case 
        endcase
      end 

    //If opcode := B-Type Inst
    OPC_BRANCH: begin
      a_sel = '1;
      b_sel = '1;
      case (inst[14:12])
          FNC_BEQ :  ALUop = ALU_ADD; 
          FNC_BNE :  ALUop = ALU_ADD; 
          FNC_BLT :  ALUop = ALU_ADD; 
          FNC_BGE :  ALUop = ALU_ADD; 
          FNC_BLTU:  ALUop = ALU_ADD; 
          FNC_BGEU:  ALUop = ALU_ADD; 
      endcase
    end

    //If opcode := LOAD-Type Inst
    OPC_LOAD: begin
      a_sel = '0;
      b_sel = '1;
      case (inst[14:12])
          FNC_LB : ALUop = ALU_ADD;
          FNC_LH : ALUop = ALU_ADD;
          FNC_LW : ALUop = ALU_ADD;
          FNC_LBU: ALUop = ALU_ADD;
          FNC_LHU: ALUop = ALU_ADD;
      endcase
    end


    //If opcode := J-Type Inst
    OPC_JAL: begin
      a_sel = '1;
      b_sel = '1;
      ALUop = ALU_ADD;
    end

    OPC_JALR: begin
      a_sel = '0;
      b_sel = '1;
      ALUop = ALU_ADD;
    end

    //If opcode := U-Type Inst
    OPC_LUI: begin
      a_sel = '0;
      b_sel = '1;
      ALUop = ALU_COPY_B;
  end

    OPC_AUIPC: begin
      a_sel = '1;
      b_sel = '1;
      ALUop = ALU_ADD;
    end


  default: begin 
    a_sel = '0;
    b_sel = '0;
  end
    endcase


  end

endmodule
