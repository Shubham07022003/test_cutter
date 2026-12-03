module rtk_noc_router #(
  parameter int PORTS = 4,
  parameter int W     = 64
) (
  input  logic                clk,
  input  logic                rst_n,
  input  logic [PORTS-1:0]    in_valid,
  input  logic [PORTS-1:0][W-1:0] in_data,
  input  logic [PORTS-1:0]    in_ready,
  output logic [PORTS-1:0]    out_valid,
  output logic [PORTS-1:0][W-1:0] out_data,
  output logic [PORTS-1:0]    out_ready
);
  genvar p;
  generate
    for (p = 0; p < PORTS; p++) begin : g_route
      assign out_valid[p] = in_valid[p];
      assign out_data[p]  = in_data[p];
      assign out_ready[p] = in_ready[p];
    end
  endgenerate
endmodule

module rtk_noc #(
  parameter int PORTS = 4,
  parameter int W     = 64
) (
  input  logic                clk,
  input  logic                rst_n,
  rtk_axi_if.slave            cfg,
  rtk_mem_if.master           mem,
  input  logic [PORTS-1:0]    in_valid,
  input  logic [PORTS-1:0][W-1:0] in_data,
  input  logic [PORTS-1:0]    in_ready,
  output logic [PORTS-1:0]    out_valid,
  output logic [PORTS-1:0][W-1:0] out_data,
  output logic [PORTS-1:0]    out_ready
);
  rtk_noc_router #(.PORTS(PORTS), .W(W)) u_router (
    .clk(clk),
    .rst_n(rst_n),
    .in_valid(in_valid),
    .in_data(in_data),
    .in_ready(in_ready),
    .out_valid(out_valid),
    .out_data(out_data),
    .out_ready(out_ready)
  );

  assign cfg.awready = 1'b1;
  assign cfg.wready  = 1'b1;
  assign cfg.arready = 1'b1;
  assign cfg.bresp   = 2'b00;
  assign cfg.bvalid  = 1'b0;
  assign cfg.rdata   = '0;
  assign cfg.rvalid  = 1'b0;

  assign mem.addr  = '0;
  assign mem.wdata = '0;
  assign mem.we    = 1'b0;
  assign mem.en    = 1'b0;
endmodule
