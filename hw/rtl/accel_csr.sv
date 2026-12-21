module accel_csr
  import accel_pkg::*;
#(
  parameter int VLEN = 256, MAT_DIM = 16, NUM_TREGS = 4, NUM_ACCS = 2,
  parameter int MXU_ROWS = 4, HBM_DATA_W = 256, ICACHE_LINES = 16,
  parameter int NUM_CORES = 2, NUM_VPUS = 2, NUM_MXUS = 2, SPAD_KB = 16
) (
  input  logic        clk,
  input  logic        rst_n,
  // Write: address from the host
  input  logic [11:0] s_axil_awaddr,
  input  logic        s_axil_awvalid,
  output logic        s_axil_awready,
  // Write: data from the host
  input  logic [31:0] s_axil_wdata,
  input  logic        s_axil_wvalid,
  output logic        s_axil_wready,
  // Write: "got it" to the host
  output logic [1:0]  s_axil_bresp,
  output logic        s_axil_bvalid,
  input  logic        s_axil_bready,
  // Read: question from the host
  input  logic [11:0] s_axil_araddr,
  input  logic        s_axil_arvalid,
  output logic        s_axil_arready,
  // Read: answer to the host
  output logic [31:0] s_axil_rdata,
  output logic [1:0]  s_axil_rresp,
  output logic        s_axil_rvalid,
  input  logic        s_axil_rready
);
  //------------------------------ Writes ------------------------------
  logic        wr_en;
  logic [31:0] start_pc;
  logic [31:0] args [8];

  // Take address and data together, only when the "got it" slot is empty
  assign wr_en          = s_axil_awvalid && s_axil_wvalid && !s_axil_bvalid;
  assign s_axil_awready = wr_en;
  assign s_axil_wready  = wr_en;
  assign s_axil_bresp   = AXI_RESP_OKAY;

  // The "got it" slot
  always_ff @(posedge clk) begin
    if (!rst_n)                              s_axil_bvalid <= 1'b0;
    else if (wr_en)                          s_axil_bvalid <= 1'b1;
    else if (s_axil_bvalid && s_axil_bready) s_axil_bvalid <= 1'b0;
  end

  // The stored values
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      start_pc <= 32'd0;
      for (int i = 0; i < 8; i++) args[i] <= 32'd0;
    end else if (wr_en) begin
      if (s_axil_awaddr == CSR_START_PC)
        start_pc <= s_axil_wdata;
      else if (s_axil_awaddr[11:5] == CSR_ARG0[11:5])
        args[s_axil_awaddr[4:2]] <= s_axil_wdata;
    end
  end

  //------------------------------ Reads -------------------------------
  logic [31:0] rd_value;

  // Ready for a question only when the answer slot is empty
  assign s_axil_arready = !s_axil_rvalid;
  assign s_axil_rresp   = AXI_RESP_OKAY;

  // Address decode: which register is the host asking for?
  always_comb begin
    case (s_axil_araddr)
      CSR_ID:       rd_value = ACCEL_ID_VALUE;
      CSR_START_PC: rd_value = start_pc;
      CSR_CFG0:     rd_value = 32'(VLEN);
      CSR_CFG1:     rd_value = {8'(MXU_ROWS), 8'(NUM_ACCS), 8'(NUM_TREGS), 8'(MAT_DIM)};
      CSR_CFG2:     rd_value = {16'(ICACHE_LINES), 16'(HBM_DATA_W)};
      CSR_CFG3:     rd_value = {16'(SPAD_KB), 4'(NUM_MXUS), 4'(NUM_VPUS), 8'(NUM_CORES)};
      default: begin
        if (s_axil_araddr[11:5] == CSR_ARG0[11:5])
          rd_value = args[s_axil_araddr[4:2]];
        else
          rd_value = 32'd0;
      end
    endcase
  end

  // The answer slot
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      s_axil_rvalid <= 1'b0;
      s_axil_rdata  <= 32'd0;
    end else if (s_axil_arvalid && s_axil_arready) begin
      s_axil_rvalid <= 1'b1;
      s_axil_rdata  <= rd_value;
    end else if (s_axil_rvalid && s_axil_rready) begin
      s_axil_rvalid <= 1'b0;
    end
  end
endmodule : accel_csr
