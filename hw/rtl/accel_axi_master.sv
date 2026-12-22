



module accel_axi_master #(
    parameter int ADDR_W = 32,
    parameter int DATA_W = 256,
    parameter int ID_W = 4
) (
    input logic clk,
    input logic rst_n,
    input logic [ID_W-1:0] core_id,     // ID of the core each AXI4 master belongs to


    // Request from the core
    input  logic              req_valid,
    output logic              req_ready,
    input  logic [ADDR_W-1:0] req_addr,
    input  logic [3:0]        req_size,

    // Response to the core
    output logic              resp_valid,
    input  logic              resp_ready,
    output logic [DATA_W-1:0] resp_data,
    output logic              resp_last,
    output logic              resp_err,

    // AXI4 read address channel (to HBM)
    output logic [ID_W-1:0]   m_axi_arid,
    output logic [ADDR_W-1:0] m_axi_araddr,
    output logic [7:0]        m_axi_arlen,
    output logic [2:0]        m_axi_arsize,
    output logic [1:0]        m_axi_arburst,
    output logic              m_axi_arvalid,
    input  logic              m_axi_arready,

    // AXI4 read data channel (from HBM)
    input  logic [ID_W-1:0]   m_axi_rid,
    input  logic [DATA_W-1:0] m_axi_rdata,
    input  logic [1:0]        m_axi_rresp,
    input  logic              m_axi_rlast,
    input  logic              m_axi_rvalid,
    output logic              m_axi_rready
);

    typedef enum logic [1:0] {IDLE, SEND_ADDR, GET_DATA} state_t;
    state_t state, next_state;

    always_ff @(posedge clk) begin
        if(!rst_n)
            state <= IDLE;
        else
            state <= next_state;
    end

endmodule