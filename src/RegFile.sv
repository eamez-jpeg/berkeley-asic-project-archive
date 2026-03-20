`default_nettype none

import opcode_pkg::*;
import alu_op_pkg::*;

module RegFile (
    input  logic [31:0] RegIdx1,
    input  logic [31:0] RegIdx2,
    input  logic [31:0] WriteData,
    input  logic WriteIndex,
    input logic RegWEn,
    input logic clk,
    input logic rst,
    output logic [31:0] ReadData1,
    output logic [31:0] ReadData2
);
    //Filling inputs with blank default values
    assign RegIdx1 = '0; 
    assign RegIdx2 = '0;
    assign WriteData = '0;
    assign WriteIndex = '0;
    assign RegWEn = '0; 
    assign clk = '0;
    assign rst = '0;
    assign ReadData1 = '0;
    assign ReadData2 = '0;

    //Instantiate 32 registers each 32 bits
    logic [31:0] reg_file [32];
    always @(posedge clk) begin
        //starting from the beginning
        if (reset) begin
            RegIdx1 = '0; 
            RegIdx2 = '0;
            WriteData = '0;
            R = '0;
            RegIdx1 = '0;
            WriteIndex = '0;
            RegWEn = '0; 
            clk = '0;
            rst = '0;
            ReadData1 = '0;
            ReadData2 = '0;

            //ASK OH, how is this synthesized? Is there a more efficent way to reset every register
            for (int i = 0; i < 32; i++) {
                reg_file[i] = '0;
            }
 
        end
        else begin
            //if trying to enq, wptr increase 1, enq data pushed onto queue
            if RegWEn:
                reg_file[WriteIndex] = WriteData;
            else: 
                ReadData1 = reg_file[RegIdx1];
                //For immediate times, I , U + J it may be garbage (optimizations)
                ReadData2 = reg_file[RegIdx2];
        end 
    end 

endmodule
