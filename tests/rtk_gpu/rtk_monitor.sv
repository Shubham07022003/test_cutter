module rtk_lane_monitor (
  input logic       clk,
  input logic       rst_n,
  input logic       valid
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // no-op
    end else if (valid) begin
      // no-op
    end
  end
endmodule

module rtk_power_ctrl (
  input  logic clk,
  input  logic rst_n,
  input  logic enable,
  output logic gated_clk
);
  assign gated_clk = enable ? clk : 1'b0;
endmodule

module rtk_tick;
  // Intentionally portless: the instance statement has no port list to clean.
endmodule

module rtk_power_ctrl_extra (
  input  logic clk,
  input  logic rst_n,
  input  logic enable,
  input  logic test_mode,
  output logic gated_clk
);
  assign gated_clk = (enable && !test_mode) ? clk : 1'b0;
endmodule
