`default_nettype none

import opcode_pkg::*;
import alu_op_pkg::*;

module RegFile (
    input  logic [4:0] read_idx1, //input data 1
    input  logic [4:0] read_idx2, //input data 2
    input  logic [31:0] write_data, //write data from MW
    input  logic [4:0] write_idx, //this is the return addr from MW
    input  logic reg_wen, //write or not
    input  logic clk,
    input  logic rst,
    output logic [31:0] read_data1, //output data 1
    output logic [31:0] read_data2 //output data 2
);
    //Instantiate 32 registers each 32 bits
    logic [31:0] reg_file [32];
    //Write will be synchronous so it can follow the cycles
    always_ff @(posedge clk) begin
        //starting from the beginning
        if (rst) begin
            // read_data1 = '0;
            // read_data2 = '0;
            //ASK OH, how is this synthesized? Is there a more efficent way to reset every register
            for (int i = 0; i < 32; i++) begin
                reg_file[i] <= '0;
            end
        end
        //write values
        else if (reg_wen && (write_idx != 5'd0)) begin
                reg_file[write_idx] <= write_data;
            end

        
    end 
    //read values
    //asychronous read, just grab the value right away
    //reading x0? --> '0, else data

    always_comb begin
        read_data1 = read_idx1 == 5'b0 ? 32'b0 : reg_file[read_idx1]; 
        read_data2 = read_idx2 == 5'b0 ? 32'b0 : reg_file[read_idx2];
    end

endmodule

`default_nettype wire