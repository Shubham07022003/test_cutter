module rtk_sm #(
  parameter int ID      = 0,
  parameter int LANES   = 8,
  parameter int DATA_W  = 64
) (
  input  logic                  clk,
  input  logic                  rst_n,
  rtk_axi_if.slave              axi,
  rtk_mem_if.master             dmem,
  rtk_tensor_if.slave           tensor,
  input  logic [LANES-1:0]      lane_valid,
  input  logic [LANES-1:0][DATA_W-1:0] a,
  input  logic [LANES-1:0][DATA_W-1:0] b,
  input  logic [2:0]            op,
  output logic [LANES-1:0][DATA_W-1:0] accum,
  output logic [LANES-1:0]      done,
  output logic [LANES-1:0][7:0] flags,
  output logic [31:0]           pc
);
  import rtk_pkg::*;

  logic [LANES-1:0] issue;
  logic [3:0]       warp_sel;
  logic [31:0]      pc_next;

  genvar g;
  generate
    for (g = 0; g < LANES; g++) begin : g_lane
      rtk_lane #(.DATA_W(DATA_W), .ID(g)) u_lane (
        .clk(clk),
        .rst_n(rst_n),
        .a(a[g]),
        .b(b[g]),
        .op(op),
        .valid(lane_valid[g]),
        .accum_in(accum[g]),
        .accum_out(accum[g]),
        .result(),
        .done(done[g]),
        .flags(flags[g])
      );
    end
  endgenerate

  rtk_warp_scheduler #(.WARPS(LANES), .ID(ID)) u_sched (
    .clk(clk),
    .rst_n(rst_n),
    .warp_valid(lane_valid),
    .warp_state('0),
    .warp_sel(warp_sel),
    .issue(issue[0]),
    .pc(pc),
    .pc_next(pc_next)
  );

  always_comb pc_next = pc + 32'd4;

  assign axi.awready = 1'b1;
  assign axi.wready  = 1'b1;
  assign axi.arready = 1'b1;
  assign axi.bresp   = 2'b00;
  assign axi.bvalid  = 1'b0;
  assign axi.rdata   = '0;
  assign axi.rvalid  = 1'b0;

  assign dmem.addr  = '0;
  assign dmem.wdata = '0;
  assign dmem.we    = 1'b0;
  assign dmem.en    = 1'b0;

  assign tensor.result = '0;
  assign tensor.done   = '0;
endmodule
