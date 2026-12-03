module rtk_lane #(
  parameter int DATA_W = 64,
  parameter int ID     = 0
) (
  input  logic                  clk,
  input  logic                  rst_n,
  input  logic [DATA_W-1:0]     a,
  input  logic [DATA_W-1:0]     b,
  input  logic [2:0]            op,
  input  logic                  valid,
  input  logic [DATA_W-1:0]     accum_in,
  output logic [DATA_W-1:0]     accum_out,
  output logic [2*DATA_W-1:0]   result,
  output logic                  done,
  output logic [7:0]            flags
);
  import rtk_pkg::*;

  logic [2*DATA_W-1:0] mul;

  always_comb begin
    mul    = a * b;
    result = '0;
    case (op)
      3'd0: result = a + b;
      3'd1: result = a - b;
      3'd2: result = mul;
      3'd3: result = {a[31:0], b[31:0]};
      default: result = a ^ b;
    endcase
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      accum_out <= '0;
      done      <= 1'b0;
      flags     <= '0;
    end else begin
      accum_out <= accum_in + result[DATA_W-1:0];
      done      <= valid;
      flags     <= {7'd0, valid};
    end
  end
endmodule
