module accel_csr
  import accel_pkg::*;
#(
  parameter int VLEN = 256, MAT_DIM = 16, NUM_TREGS = 4, NUM_ACCS = 2,
  parameter int MXU_ROWS = 4, HBM_DATA_W = 256, ICACHE_LINES = 16,
  parameter int NUM_CORES = 2, NUM_VPUS = 2, NUM_MXUS = 2, SPAD_KB = 16
) (
  input  logic        clk,
  input  logic        rst_n,
  // Question from the host
  input  logic [11:0] s_axil_araddr,
  input  logic        s_axil_arvalid,
  output logic        s_axil_arready,
  // Answer to the host
  output logic [31:0] s_axil_rdata,
  output logic [1:0]  s_axil_rresp,
  output logic        s_axil_rvalid,
  input  logic        s_axil_rready
);
  logic [31:0] rd_value;

  // Ready for a question only when the answer slot is empty
  assign s_axil_arready = !s_axil_rvalid;
  assign s_axil_rresp   = AXI_RESP_OKAY;   // "no error"

  // Address decode: which register is the host asking for?
  always_comb begin
    case (s_axil_araddr)
      CSR_ID:   rd_value = ACCEL_ID_VALUE;
      CSR_CFG0: rd_value = 32'(VLEN);
      CSR_CFG1: rd_value = {8'(MXU_ROWS), 8'(NUM_ACCS), 8'(NUM_TREGS), 8'(MAT_DIM)};
      CSR_CFG2: rd_value = {16'(ICACHE_LINES),16'(HBM_DATA_W)};       // BLANK A
      CSR_CFG3: rd_value = {16'(SPAD_KB), 4'(NUM_MXUS), 4'(NUM_VPUS), 8'(NUM_CORES)};
      default:  rd_value = 32'd0;
    endcase
  end

  // The answer slot
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      s_axil_rvalid <= 1'b0;               // reset: slot starts empty
      s_axil_rdata  <= 32'd0;
    end else if (s_axil_arvalid && s_axil_arready) begin
      s_axil_rvalid <= 1'b1;               // question passed: fill the slot
      s_axil_rdata  <= rd_value;
       end else if (s_axil_rvalid && s_axil_rready) begin        // BLANK B
      s_axil_rvalid <= 1'b0;               // answer passed: empty the slot
    end
  end
endmodule : accel_csr
