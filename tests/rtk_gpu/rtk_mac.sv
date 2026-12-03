module rtk_mac #(
  parameter int W = 64
) (
  input  logic          clk,
  input  logic          rst_n,
  input  logic [W-1:0]  a,
  input  logic [W-1:0]  b,
  input  logic          clear,
  output logic [2*W-1:0] acc
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      acc <= '0;
    end else if (clear) begin
      acc <= '0;
    end else begin
      acc <= acc + (a * b);
    end
  end
endmodule

module rtk_mac_array #(
  parameter int W = 64,
  parameter int N = 8
) (
  input  logic                  clk,
  input  logic                  rst_n,
  input  logic [N-1:0]          clear,
  input  logic [N-1:0][W-1:0]   a,
  input  logic [N-1:0][W-1:0]   b,
  output logic [N-1:0][2*W-1:0] acc
);
  genvar i;
  generate
    for (i = 0; i < N; i++) begin : g_mac
      rtk_mac #(.W(W)) u_mac (
        .clk(clk),
        .rst_n(rst_n),
        .a(a[i]),
        .b(b[i]),
        .clear(clear[i]),
        .acc(acc[i])
      );
    end
  endgenerate
endmodule
