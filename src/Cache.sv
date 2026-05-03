`default_nettype none

import const_pkg::*;

module cache #(
  parameter int unsigned LINES          = 64,
  parameter int unsigned CPU_WIDTH      = CPU_INST_BITS,
  parameter int unsigned WORD_ADDR_BITS = CPU_ADDR_BITS - $clog2(CPU_INST_BITS/8)
) (
  input  logic                         clk,
  input  logic                         reset,
 
  input  logic                         cpu_req_valid,
  output logic                         cpu_req_ready,
  input  logic [WORD_ADDR_BITS-1:0]    cpu_req_addr,
  input  logic [CPU_WIDTH-1:0]         cpu_req_data,
  input  logic [3:0]                   cpu_req_write,

  output logic                         cpu_resp_valid,
  output logic [CPU_WIDTH-1:0]         cpu_resp_data,

  output logic                         mem_req_valid,
  input  logic                         mem_req_ready,
  output logic [WORD_ADDR_BITS-1:$clog2(MEM_DATA_BITS/CPU_WIDTH)] mem_req_addr,
  output logic                         mem_req_rw,
  output logic                         mem_req_data_valid,
  input  logic                         mem_req_data_ready,
  output logic [MEM_DATA_BITS-1:0]     mem_req_data_bits,
  output logic [(MEM_DATA_BITS/8)-1:0] mem_req_data_mask,

  input  logic                         mem_resp_valid,
  input  logic [MEM_DATA_BITS-1:0]     mem_resp_data
);


  //SRAM Interface
  logic ce;
  logic rstb;
  logic we;
  logic [3:0] wmask;
  logic [ADDR_WIDTH: 0] addr; 
  logic [WIDTH-1:0] din; 
  logic [WIDTH-1:0] dout;

  // Implement your cache here, then delete this comment
  typedef enum logic [2:0] {
    IDLE = 3'b000; 
    READ_CACHE = 3'b001; 
    READ_MEM = 3'b010; 
    WRITE_CACHE = 3'b011; 
    WRITE_MEM = 3'b100; 
    WRITE_VALUE = 3'b101; 
    REPLACEMENT = 3'b110; 
  } state_t 

  state_t, next_state;
  

  
  //SRAM Interface
  sram22_256x32m4w8 data_sram0 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram_we),
  .wmask(wmask),
  .addr (addr),
  .din  (sram0_din),
  .dout (dout)
);

sram22_256x32m4w8 data_sram1 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram_we),
  .wmask(wmask),
  .addr (addr),
  .din  (sram1_din),
  .dout (dout)
);

sram22_256x32m4w8 data_sram2 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram_we),
  .wmask(wmask),
  .addr (addr),
  .din  (sram2_din),
  .dout (dout)
);

sram22_256x32m4w8 data_sram3 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram_we),
  .wmask(wmask),
  .addr (addr),
  .din  (sram2_din),
  .dout (dout)
);

always_ff @(posedge clk) begin
  state <= next_state;
  //STUFF THAT TRANSITIONS


end

always_comb begin


  unique case (state)
  IDLE: begin
        //Change stuff


        if (                                                              )
          next_state = ;
      end

      READ_CACHE: begin
        //Change stuff


        if ()
          next_state = ;
      end

      READ_ADDR: begin
        //Change stuff
        //send out address
        //if request is ready (mem_req_ready)
        //cycle counter += 1; 
        //addr = mem_resp_data;
        //next_state = write_cache;
        //else cycleback
        //next_state = READ_ADDR;
        mem_req_valid = 1'b1;
        mem_req_addr = (cpu_req_addr >> 4) + cyclecount;
        if (!mem_req_rdy) begin
          next_state = READ_ADDR;
        end else (mem_req_rdy) begin
          next_state = WRITE_CACHE;
        end
      end

      
      WRITE_CACHE: begin
        //Change stuff 
        //(mem_resp_valid)
        //Write the 128 bits
        //SRAM0 = data[31:0]
        //SRAM1 = data[63:32]
        //SRAM2 = data[95:63]
        //SRAM3 = data[127:96]
        //plus counters
        //if cyclecount < 4, go back to read addr
        //else, update meta data! go to idle
        if (mem_resp_val) begin
          sram_we = 1'b1;
          sram0_din = mem_resp_data[31:0];
          sram1_din = mem_resp_data[63:32];
          sram2_din = mem_resp_data[95:64];
          sram3_din = mem_resp_data[127:96];
          if (cyclecount < 4) begin
            cyclecount += 1'b1;
            next_state = READ_ADDR;
          end
          
        end
        else begin
          beat = 0;
          next_state = WRITE_CACHE;
        end 
      end

      WRITE_VALUE: begin
        //Change stuff


        if ()
          next_state = ;
      end

      WRITE_MEM: begin
        //Change stuff


        if ()
          next_state = ;
      end

      REPLACEMENT: begin
        //Change stuff


        if ()
          next_state = ;
      end
      default: begin
        //Change stuff


        if ()
          next_state = ;
      end

    endcase
  end

//ASSIGN STATEMENTs
 
endmodule
