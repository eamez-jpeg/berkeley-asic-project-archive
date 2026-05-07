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
//===Instantiations===

localparam int DATA_WIDTH = 32;
localparam int DATA_ADDR_WIDTH = 8;
localparam int META_ADDR_WIDTH = 6;
localparam int TAG_WIDTH = 20;



  //SRAM Interface
  //TODO Name them correctly
  logic ce;
  logic rstb;
  logic sram0_we;
  logic sram1_we;
  logic sram2_we;
  logic sram3_we;

  logic [3:0] data_wmask;
  logic [DATA_ADDR_WIDTH-1: 0] sram_addr; //The same address will be broadcasted to all SRAM. 
  logic [META_ADDR_WIDTH-1:0] metadata_addr;
  //The SRAMS will have different inputs to load in 4 words at a time
  logic [31:0] sram0_din, sram1_din, sram2_din, sram3_din;
  logic [31:0] sram0_dout, sram1_dout, sram2_dout, sram3_dout;

  logic [31:0] metadata_din;
  logic [31:0] metadata_dout;
  logic [3:0] metadata_wmask; 
  logic metadata_we;

  logic [WORD_ADDR_BITS-1:0] req_addr_reg;
  logic [CPU_WIDTH-1:0] req_data_reg;
  logic [3:0] req_write_reg;

  logic [TAG_WIDTH-1:0] tag_reg;
  logic [5:0] index_reg;
  logic [1:0] word_lane_reg;

  logic block_valid;
  logic [TAG_WIDTH-1:0] block_tag;

  logic hit;
  logic is_read;
  logic is_write;
  logic [1:0] stall_counter;
  logic [1:0] next_stall_counter;

  logic cpu_req_fire;
  logic mem_req_fire;

  assign rstb = ~reset;
  assign ce = 1'b1;



  typedef enum logic [3:0] {
    IDLE = 3'b000,
    LOOKUP = 3'b001,
    READ_CACHE = 3'b010,
    READ_MEM = 3'b011,
    LOAD_CACHE = 3'b100,
    WRITE_MEM_REQUEST = 3'b101,
    WRITE_MEM_DATA = 3'b110,
    WRITE_CACHE = 3'b111
  } state_t;

state_t state, next_state;
  
  //=== SRAM Interface ===
  sram22_256x32m4w8 data_sram0 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram0_we),
  .wmask(data_wmask),
  .addr (sram_addr),
  .din  (sram0_din),
  .dout (sram0_dout)
);

sram22_256x32m4w8 data_sram1 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram1_we),
  .wmask(data_wmask),
  .addr (sram_addr),
  .din  (sram1_din),
  .dout (sram1_dout)
);

sram22_256x32m4w8 data_sram2 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram2_we),
  .wmask(data_wmask),
  .addr (sram_addr),
  .din  (sram2_din),
  .dout (sram2_dout)
);

sram22_256x32m4w8 data_sram3 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram3_we),
  .wmask(data_wmask),
  .addr (sram_addr),
  .din  (sram3_din),
  .dout (sram3_dout)
);

sram22_64x32m4w8 metadata_sram (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (metadata_we),
  .wmask(metadata_wmask),
  .addr (metadata_addr),
  .din  (metadata_din),
  .dout (metadata_dout)
);

//=== Sequential State Register Transfer Block ===
always_ff @(posedge clk) begin
  if (reset) begin
    state <= IDLE;
    stall_counter <= '0;
    req_addr_reg  <= '0;
    req_data_reg  <= '0;
    req_write_reg <= '0;
  end else begin 
    state <= next_state;
    stall_counter <= next_stall_counter;
    end 


    //CHANGE
    if ((state == IDLE || state == READ_CACHE) && cpu_req_fire) begin //State must be idle so we do not latch values from CPU during cache processing. Also allow read cache to accept the next request 
    //Transfer data from cpu to cache internal registers. 
    //We save these values because after leaving IDLE, cache may take multiple cycles, and input from CPU changes. 
      req_addr_reg <= cpu_req_addr;
      req_data_reg <= cpu_req_data;
      req_write_reg <= cpu_req_write; // Which bytes should be written

  end 
end

//===Combinational Decoding and Datapath logic Block ===
always_comb begin
  
  // Handshake Flags
  cpu_req_fire = cpu_req_valid && cpu_req_ready; 
  mem_req_fire = mem_req_valid && mem_req_ready;



  
  tag_reg = req_addr_reg[29:10]; 
  index_reg = req_addr_reg[9:4]; //Tells us which cache block we want
  //sram_addr_reg = {req_addr_reg[9:4], req_addr_reg[3:2]} // Top bits are the Index to choose the cache block we care about, bottom two bits are msb of offset to choose the 
  word_lane_reg = req_addr_reg[1:0]; //The LSB chooses which word lane of the 128 bit segment we want. 


  //metadata_SRAM
  block_valid = metadata_dout[20];
  block_tag = metadata_dout[19:0]; //Tag that we read from metadata_sram 
  //Decision Flags 
  hit = block_valid && (block_tag == tag_reg);
  is_read = (req_write_reg == 4'b0000);
  is_write = (req_write_reg != 4'b0000);

  //Write Enable Demux
  //With our write through scheme, we only want to write 32 bits to a single location in memory
  // -->sram_addr chooses the SRAM and the cache block.
  // --> Because a 128 memory segment is distributed between 4 srams, the LSB can tell us which SRAM we care about
  end


//=== Combinational FSM / Controller Block ===
always_comb begin
  //Initialize 
  next_state = state;
  next_stall_counter = stall_counter;

  //Instantiate evberything to zero 
  cpu_req_ready = 1'b0;
  //cpu_req_ready = ~reset;
  cpu_resp_valid = 1'b0;
  //cpu_resp_data = '0;

  mem_req_valid = 1'b0;
  mem_req_rw = 1'b0;
  mem_req_addr = '0;

  mem_req_data_valid = 1'b0;
  mem_req_data_bits = '0;
  mem_req_data_mask = '0;

  sram0_we = 1'b0;
  sram1_we = 1'b0;
  sram2_we = 1'b0;
  sram3_we = 1'b0;
  metadata_we = 1'b0;

  data_wmask = 4'b0000;
  metadata_wmask = 4'b0000;

  sram_addr = {index_reg, req_addr_reg[3:2]};
  metadata_addr = index_reg;

  sram0_din = '0;
  sram1_din = '0;
  sram2_din = '0;
  sram3_din = '0;
  metadata_din = '0;
  

  unique case (state)
  IDLE: begin
    //accept CPU request and send index to SRAM for reading (takes 1 cycle) 
    //We will need a lookup state in order to actually read 


    //Logic for the ready signals
    cpu_req_ready = 1'b1; //Ready for something.
  

    //---Next States---
    if (cpu_req_fire) begin
    // latch request
    // start SRAM read
      metadata_addr = cpu_req_addr[9:4];
      sram_addr = {cpu_req_addr[9:4], cpu_req_addr[3:2]}; //Index and MSB of offset to choose the sram. Constructing the current address 
      next_state = LOOKUP;
    end
      end


  LOOKUP: begin 
    // After waiting a cycle for SRAM output, we can read the relevant data. 
    // Based on the request, we can decide the next state.
    //---Next States---
    //Invalid read
    //Valid read
    if (hit && is_read) begin
      next_state = READ_CACHE;
    end
    //Write
    else if (is_write) begin
      next_state = WRITE_CACHE;
    end else begin
      next_state = READ_MEM; 

    end 
    end 
      
  READ_CACHE: begin
    //VALID READ
    //return instruction for old req_addr_reg
  //simultaneously accept next icache_addr CHANGE
    // cpu_resp_valid = 1'b1;
    // cpu_req_ready = 1'b1; //Release core stall when data is valid 
    // case(word_lane_reg) //Word lane decides which sram to use. 
    // 2'b00: cpu_resp_data = sram0_dout;
    // 2'b01: cpu_resp_data = sram1_dout;
    // 2'b10: cpu_resp_data = sram2_dout;
    // 2'b11: cpu_resp_data = sram3_dout;
    // endcase

    //  // While returning current instruction, also accept next PC request.
    //  //Found this bug by looking at the waveforms and noticing that we were not latching the icache pc instruction every cycle. 
    //  //!!! CHANGE
    // if (cpu_req_fire) begin
    //   metadata_addr = cpu_req_addr[9:4];
    //   sram_addr = {cpu_req_addr[9:4], cpu_req_addr[3:2]};
    //   next_state = LOOKUP;
    // end else begin
    //   next_state = IDLE;
    // end
    cpu_resp_valid = 1'b1;
  cpu_req_ready  = 1'b1;

  case (word_lane_reg)
    2'b00: cpu_resp_data = sram0_dout;
    2'b01: cpu_resp_data = sram1_dout;
    2'b10: cpu_resp_data = sram2_dout;
    2'b11: cpu_resp_data = sram3_dout;
    default: cpu_resp_data = '0;
  endcase

  next_state = IDLE;
  end

  READ_MEM: begin
    mem_req_valid = 1'b1; //Requesting values from memory
    mem_req_rw = 1'b0; //Reading the values only 
    mem_req_addr = {tag_reg, index_reg, 2'b00}; //current tag_reg, index_reg, + which word lane we are in
    if (mem_req_fire) begin // cont. only if ready 
      next_state = LOAD_CACHE;
    end else begin //stay if not ready 
      next_state = READ_MEM;
    end
  end

  
  LOAD_CACHE: begin
    if (mem_resp_valid) begin //if our values requested from memory are valid do this
      sram0_we = 1'b1; // Writing to sram, we on!
      sram1_we = 1'b1; // Writing to sram, we on!
      sram2_we = 1'b1; // Writing to sram, we on!
      sram3_we = 1'b1; // Writing to sram, we on!
      data_wmask = 4'b1111; // Write everything :) 
      sram_addr = {index_reg, stall_counter}; //index register + word lane offset
      sram0_din = mem_resp_data[31:0];
      sram1_din = mem_resp_data[63:32];
      sram2_din = mem_resp_data[95:64];
      sram3_din = mem_resp_data[127:96];
      if (stall_counter < 2'd3) begin //cont. 4 times
        next_stall_counter =  stall_counter + 1'd1; //increment
        next_state = LOAD_CACHE; //continue to read memory in order to work on it. 
      end else begin
        next_stall_counter = '0;
        metadata_we = 1'b1;
        metadata_wmask = 4'b1111;
        metadata_addr = index_reg; //just in that address
        metadata_din = {{11{1'b0}},{1'b1, tag_reg}};//0s, 1 valid, and add tags
        next_state = LOOKUP;
    end 
    end else begin
      next_state = LOAD_CACHE;
    end
  end

  WRITE_CACHE: begin
    //In a write through policy, we should write to cache then memory
    if (is_write) begin
      case(word_lane_reg) //Word lane decides which sram to use. 
      2'b00: sram0_we = 1; 
      2'b01: sram1_we = 1;
      2'b10: sram2_we = 1;
      2'b11: sram3_we = 1;
      endcase

    sram_addr = {index_reg, req_addr_reg[3:2]}; //index register + 128 bit section. 
    //Broadcasting the data to all Sram, what is actually written is selected by the word_lane_reg. 
    sram0_din = req_data_reg[31:0];
    sram1_din = req_data_reg[31:0];
    sram2_din = req_data_reg[31:0];
    sram3_din = req_data_reg[31:0];

    data_wmask = req_write_reg;
    cpu_req_ready = 1'b1;
    cpu_resp_valid = 1'b1;
    
    next_state = WRITE_MEM_REQUEST; 
      end
  end

WRITE_MEM_REQUEST: begin
        //After writing to cache, we need to tell memory where to write 
        mem_req_addr = req_addr_reg[29:2] ; //28 bits 2Mx16B
        mem_req_rw = 1'b1; //writing to memeory 
        mem_req_valid = 1'b1;// We are ready to send to provide an address for memory

        if (mem_req_ready) begin // The memory is ready to recieve an address. 
          next_state = WRITE_MEM_DATA;
        end else begin
          next_state = WRITE_MEM_REQUEST;
        end
          
      end

  WRITE_MEM_DATA: begin 
    //After the address can be sent to memory, we now need to send the actual data. 
    mem_req_data_valid = 1'b1; //Ready to send values to memory
    mem_req_data_bits = {sram3_dout, sram2_dout, sram1_dout, sram0_dout};
    mem_req_data_mask = {12'b0, req_write_reg} << {req_addr_reg[3:2], 2'b00}; //16-bit memory byte mask = bytes we want to write within one 32-bit word shifted into the 32-bit word lane we care about

    if (mem_req_data_ready) begin
      next_state = IDLE; //We are done
    end else begin
      next_state = WRITE_MEM_DATA; 
    end
  end

  
   default: begin
    next_state = IDLE;
  end


  endcase
  end


  // REPLACEMENT: begin
  //       //Change stuff
  //       if ()
  //         next_state = ;
  //     end
  //     default: begin
  //       //Change stuff


  //       if ()
  //         next_state 

//ASSIGN STATEMENTs
 
endmodule
