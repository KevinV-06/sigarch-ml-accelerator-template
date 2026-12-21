module accel_core
  import accel_pkg::*;
(
  input  logic         clk,
  input  logic         rst_n,
  // From and to the register block
  input  logic         start,
  input  logic [31:0]  start_pc,
  output logic         core_done,
  // To the memory port
  output logic         req_valid,
  input  logic         req_ready,
  output logic [31:0]  req_addr,
  // From the memory port
  input  logic         resp_valid,
  input  logic [255:0] resp_rdata
);
  typedef enum logic [2:0] { IDLE, FETCH, FETCH_WAIT, EXEC, MEM, MEM_WAIT } state_t;
  state_t      state;
  logic [31:0] pc;
  logic [31:0] instr;
  logic        is_ecall, is_mem;
  logic [31:0] mem_addr;

  // Decode (just enough for now)
  assign is_ecall = (instr == 32'h0000_0073);
  assign is_mem   = 1'b0;     // TODO: loads and stores
  assign mem_addr = 32'd0;    // TODO: loads and stores

  // Which step am I on?
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      state <= IDLE;
    end else begin
      case (state)
        IDLE:       if (start)                  state <= FETCH;
        FETCH:      if (req_valid && req_ready) state <= FETCH_WAIT;
        FETCH_WAIT: if (resp_valid)             state <= EXEC;
        EXEC:       if (is_ecall)               state <= IDLE;
                    else if (is_mem)            state <= MEM;
                    else                        state <= FETCH;
        MEM:        if (req_valid && req_ready) state <= MEM_WAIT;
        MEM_WAIT:   if (resp_valid)             state <= FETCH;
        default:                                state <= IDLE;
      endcase
    end
  end

  // Which instruction am I on?
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      pc <= 32'd0;
    end else if (start) begin
      pc <= start_pc;
    end else if (state == EXEC) begin
      pc <= pc + 32'd4;
    end
  end

  // Catch the instruction when it arrives
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      instr <= 32'd0;
    end else if (state == FETCH_WAIT && resp_valid) begin
      instr <= resp_rdata[31:0];
    end
  end

  // Talk to memory, and say when the program is finished
  assign req_valid = (state == FETCH) || (state == MEM);
  assign req_addr  = (state == FETCH) ? pc : mem_addr;
  assign core_done = (state == EXEC) && is_ecall;
endmodule : accel_core
