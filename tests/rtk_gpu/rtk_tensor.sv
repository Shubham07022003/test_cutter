module rtk_accum #(
  parameter int W = 64
) (
  input  logic          clk,
  input  logic          rst_n,
  input  logic          clear,
  input  logic [W-1:0]  din,
  output logic [W-1:0]  dout
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      dout <= '0;
    end else if (clear) begin
      dout <= '0;
    end else begin
      dout <= dout + din;
    end
  end
endmodule

module rtk_tensor_core #(
  parameter int LANES = 8
) (
  input  logic                     clk,
  input  logic                     rst_n,
  rtk_tensor_if.slave              tif,
  rtk_mem_if.master                mem,
  input  logic [LANES-1:0]         clear,
  input  logic [LANES-1:0][63:0]   a,
  input  logic [LANES-1:0][63:0]   b,
  output logic [LANES-1:0][127:0]  acc,
  output logic [63:0]              sum_out,
  output logic [LANES-1:0]         done
);
  logic [LANES-1:0][127:0] mac_acc;
  logic [63:0]             acc_sum;

  rtk_mac_array #(.W(64), .N(8)) u_mac_array (
    .clk(clk),
    .rst_n(rst_n),
    .clear(clear),
    .a(a),
    .b(b),
    .acc(mac_acc)
  );

  rtk_accum #(.W(64)) u_acc (
    clk,
    rst_n,
    clear[0],
    mac_acc[0][63:0],
    acc_sum
  );

  assign acc      = mac_acc;
  assign sum_out  = acc_sum;
  assign done     = '0;

  assign mem.addr  = '0;
  assign mem.wdata = '0;
  assign mem.we    = 1'b0;
  assign mem.en    = 1'b0;

  assign tif.result = '0;
  assign tif.done   = '0;
endmodule
