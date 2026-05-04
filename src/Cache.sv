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
  //SRAM Interface
  //TODO Name them correctly
  logic ce;
  logic rstb;
  logic we;
  logic [3:0] wmask; //TODO: Figure out if the wmask is shared between all of the SRAM 
  logic [ADDR_WIDTH: 0] sram_addr; //The same address will be broadcasted to all SRAM. 
  //The SRAMS will have different inputs to load in 4 words at a time
  logic [WIDTH-1:0] sram0_din; 
  logic [WIDTH-1:0] sram1_din; 
  logic [WIDTH-1:0] sram2_din; 
  logic [WIDTH-1:0] sram3_din; 
  logic [WIDTH-1:0] metadata_din; 
  logic [WIDTH-1:0] sram0_dout; 
  logic [WIDTH-1:0] sram1_dout; 
  logic [WIDTH-1:0] sram2_dout; 
  logic [WIDTH-1:0] sram3_dout; 
  logic [WIDTH-1:0] metadata_dout;

  //FSM Inter-State Variables
  logic [3:0] stall_counter; // Or beat?
  logic [WORD_ADDR_BITS-1:0] req_addr_reg; 
  logic [CPU_WIDTH-1:0] req_data_reg;
  logic [3:0] req_write_reg; 

  logic [19:0] tag_reg; 
  logic [5:0] index_reg; 
  logic [7:0] sram_addr_reg; 
  logic block_valid; 
  logic [19:0] block_tag; 

  //Decision Flags 
  logic hit; 
  logic is_read; 
  logic is_write; 
  logic [1:0] stall_counter; //TODO. IDK how large the counter should be yet. 

  //Handshake Protocol Flags
  logic cpu_req_fire, mem_fire; 

  typedef enum logic [2:0] {
    IDLE = 3'b000; 
    LOOKUP = 3'b001;
    READ_CACHE = 3'b010; 
    READ_MEM = 3'b011; 
    LOAD_CACHE = 3'b100; 
    WRITE_MEM = 3'b101; 
    WRITE_VALUE = 3'b110; 
    REPLACEMENT = 3'b111; 
  } state_t 

  state_t, next_state;
  
  //=== SRAM Interface ===
  sram22_256x32m4w8 data_sram0 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram0_we),
  .wmask(wmask),
  .addr (sram_addr),
  .din  (sram0_din),
  .dout (sram0_dout)
);

sram22_256x32m4w8 data_sram1 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram1_we),
  .wmask(wmask),
  .addr (sram_addr),
  .din  (sram1_din),
  .dout (sram1_dout)
);

sram22_256x32m4w8 data_sram2 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram2_we),
  .wmask(wmask),
  .addr (sram_addr),
  .din  (sram2_din),
  .dout (sram2_dout)
);

sram22_256x32m4w8 data_sram3 (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram3_we),
  .wmask(wmask),
  .addr (sram_addr),
  .din  (sram3_din),
  .dout (sram3_dout)
);

sram22_64x32m4w8 metadata_sram (
  .clk  (clk),
  .rstb (rstb),
  .ce   (ce),
  .we   (sram_we),
  .wmask(wmask),
  .addr (metadata_addr),
  .din  (metadata_din),
  .dout (metadata_dout)
);

//=== Sequential State Register Transfer Block ===
always_ff @(posedge clk) begin
  if (reset) begin
    state <= IDLE;
    state_counter <= '0;
    req_addr_reg  <= '0;
    req_data_reg  <= '0;
    req_write_reg <= '0;
  end else if (cpu_req_fire) begin
    //Transfer data from cpu to cache internal registers. 
    req_addr_reg <= cpu_req_addr;
    req_data_reg <= cpu_req_data;
    req_write_reg <= cpu_req_write;

  end else begin 
    state <= next_state;
    stall_counter <= next_stall_counter;
    end 
end

//===Combinational Decoding and Datapath logic Block ===
always_comb begin
  
  // Handshake Flags
  cpu_req_fire = cpu_req_valid && cpu_req_ready; 
  mem_req_fire = mem_req_valid && mem_req_ready;

  
  tag_reg = req_addr_reg[29:10]; 
  index_reg = req_addr_reg[9:4]; //Tells us which cache block we want
  sram_addr_reg = {req_addr_reg[9:4], req_addr_reg[1:0]} // Top bits are the Index to choose the cache block we care about, bottom two bits are lsb of offset to choose the word lane.
  word_lane_reg = req_addr_reg[1:0]; //The LSB chooses which word lane of the 128 bit segment we want. 


  //metadata_SRAM
  //TODO INITIALIZE THE METADATA_DOUT
  block_dirty_bit = metadata_dout[21];
  block_valid = metadata_dout[20];
  block_tag = metadata_dout[19:0]; //Tag that we read from metadata_sram 
  metadata_addr = req_addr_reg[9:4]; //Index chooses the cache block 

  //Decision Flags 
  hit = stored_valid && (stored_tag == req_tag);
  is_read = req_write_reg == 4'b0000;
  is_write = req_write_reg != 4'b0000;
  stall_counter = 'b0;

  //Write Enable Demux
  //With our write through scheme, we only want to write 32 bits to a single location in memory
  // -->sram_addr chooses the SRAM and the cache block.
  // --> Because a 128 memory segment is distributed between 4 srams, the LSB can tell us which SRAM we care about
  end



end 

//=== Combinational FSM / Controller Block ===
always_comb begin
  //Initialize 
  next_state = state;
  next_stall_counter = stall_counter;
  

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
      sram_we = 1'b0;
      metadata_addr = cpu_req_addr[9:4]; //
      sram_addr = {cpu_req_addr[9:4], cpu_req_addr[3:2]}; //Index and MSB of offset to choose the sram. Constructing the current address 
      next_state = LOOKUP;
    end
      end


  LOOKUP: begin 
    // After waiting a cycle for SRAM output, we can read the relevant data. 
    // Based on the request, we can decide the next state.
    //---Next States---
    //Invalid read
    if (!block_valid && is_read) begin
      next_state = READ_MEM;
    end
    //Valid read
    else if (block_valid && is_read) begin
      next_state = READ_CACHE;
    end
    //Write
    else if (is_write) begin
      next_state = LOAD_CACHE;
    end

    end 
      
  READ_CACHE: begin

        //---Next States---
        if (cpu_req_fire)
          next_state = ;
      end

  READ_MEM: begin
    //IF YOU LOOK AT EXTMEMMODEL.SV WE CAN SEE THAT THE DEPTH IS 2M X 16 BYTES, IT TAKES 4 BITS TO CHOOSE BTWN 16 BYTES,
    //TAKE OUT THE 4 BC IT TAKES 4 BITS TO CHOOSE BTWN 16 BYTES AND WE DONT CARE ABOUT THAT IN MEMORY
    // WE DONT CARE CAUSE WHEN WE ARE CALLING A SPECIFIC LINE LIKE WE ARE CALLING THE ENTIRE LINE :) 
    //REMEMBER IN RISC 151 WE WERE USING MASKS JUST WRITE ITS 2M BY 16 BYTES THATS LITERALLY WHAT YOU HAVE TO DO
    //WRITTING A WHOLE PARAGRAPH OF DOCUMENTATION IS BAD TOO "LOOK AT OUR ARGUMENTS IN THE COMMENTS"- EDGAR AMEZCUA
    // that makes sense.
    mem_req_valid = 1'b1; //Requesting values from memory
    mem_req_rw = 1'b0; //Reading the values only 
    mem_req_addr = {tag_reg, index_reg, 2'b00} + stall_counter; //current tag_reg, index_reg, + which word lane we are in
    if (mem_req_rdy) begin // cont. only if ready 
      next_state = LOAD_CACHE;
    end else begin //stay if not ready 
      next_state = READ_MEM;
    end
  end

  
  LOAD_CACHE: begin
    if (mem_resp_val) begin //if our values requested from memory are valid do this
      sram0_we = 1'b1; // Writing to sram, we on!
      sram1_we = 1'b1; // Writing to sram, we on!
      sram2_we = 1'b1; // Writing to sram, we on!
      sram3_we = 1'b1; // Writing to sram, we on!
      wmask = 4'b1111; // Write everything :) 
      sram_addr = {index_reg, stall_counter}; //index register + word lane
      sram0_din = mem_resp_data[31:0];
      sram1_din = mem_resp_data[63:32];
      sram2_din = mem_resp_data[95:64];
      sram3_din = mem_resp_data[127:96];
      if (stall_counter < 3) begin //cont. 4 times
        next_stall_counter =  stall_counter + 1'd1; //increment
        next_state = READ_MEM; //continue to read memory in order to work on it. 
      end else begin
        stall_counter = 0; //reset stall counter back to 0.
        metadata_addr = index_reg; //just in that address
        metadata_din = {{11{1'b0}},{1'b1, tag_reg}};//0s, 1 valid, and add tags
        next_state = IDLE;
    end 
    end else begin
      next_state = LOAD_CACHE;
    end
  end

  WRITE_CACHE: begin
    //In a write through policy, we should write to cache and memory
    if (is_write) begin
      case(word_lane_reg) //Word lane decides which sram to use. 
      2'b00: sram0_we = 1; 
      2'b01: sram1_we = 1;
      2'b10: sram2_we = 1;
      2'b11: sram3_we = 1;
      endcase

    sram_addr = {index_reg, req_addr_reg[1:0]}; //index register + word lane
    sram0_din = req_data_reg[31:0];
    sram1_din = req_data_reg[31:0];
    sram2_din = req_data_reg[31:0];
    sram3_din = req_data_reg[31:0];

    cpu_req_rdy = 1'b1;
    next_state = WRITE_MEM;
      end

  CHECK_MEM: begin 
    mem_req_valid = 1'b1; //Requesting values from memory
    mem_req_rw = 1'b0; //Reading the values only 
    mem_req_addr = {tag_reg, index_reg, 2'b00} + stall_counter; //current tag_reg, index_reg, + which word lane we are in
    if (mem_req_rdy) begin // cont. only if ready 
      next_state = LOAD_CACHE;
    end else begin //stay if not ready 
      next_state = READ_MEM;
    end



  end

  WRITE_MEM: begin
        //Change stuff
        mem_req_addr = {tag_reg, index_reg, 2'b00} + req_addr_reg[3:2]; 
        mem_req_rw = 1'b1; //writing to memeory 
        if (mem_req_data_ready) begin
          mem_req_data_valid = 1'b1;
          mem_req_data_bits = {sram3_dout, sram2_dout, sram1_dout, sram0_dout};
          mem_req_data_mask = 16'h000F << {req_addr_reg[3:2], 2'b00};
          next_state = IDLE;
        end else begin
          next_state = WRITE_MEM;
        end
      end

  // REPLACEMENT: begin
  //       //Change stuff
  //       if ()
  //         next_state = ;
  //     end
  //     default: begin
  //       //Change stuff


  //       if ()
  //         next_state = ;
      end

    endcase
  end

//ASSIGN STATEMENTs
 
endmodule
