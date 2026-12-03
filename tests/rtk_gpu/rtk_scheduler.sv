module rtk_warp_scheduler #(
  parameter int WARPS = 8,
  parameter int ID    = 0
) (
  input  logic                    clk,
  input  logic                    rst_n,
  input  logic [WARPS-1:0]        warp_valid,
  input  logic [WARPS-1:0][3:0]   warp_state,
  output logic [3:0]              warp_sel,
  output logic                    issue,
  output logic [31:0]             pc,
  input  logic [31:0]             pc_next
);
  import rtk_pkg::*;

  logic [31:0] sb_head;
  logic [7:0]  sb_count;
  logic [31:0] sb_head_pos;
  logic [7:0]  sb_count_pos;

  // Nets used by the macro-wildcard / macro-ref instances below.
  logic [31:0] head;
  logic [31:0] sb_head_macro;
  logic [7:0]  sb_count_macro;
  logic [7:0]  sb_count_x;

  // `.*` supplied through a macro bundle plus an explicit override: the whole
  // instance must stay untouched so the implicit ref binding is not dropped.
  `define RTK_REF_WC .*, .count(sb_count_x)
  rtk_ref_table u_ref_wc (
    .clk(clk),
    .rst_n(rst_n),
    `RTK_REF_WC
  );

  // A macro bundle that carries a named mandatory ref connection. Macro members
  // cannot be mapped to formals safely, so the instance must stay untouched.
  `define RTK_REF_BUNDLE .clk(clk), .rst_n(rst_n), .head(sb_head_macro), .count(sb_count_macro)
  rtk_ref_table u_ref_macro (`RTK_REF_BUNDLE);



  // A macro that expands to a lone `.*`: deleting the macro would drop the
  // implicit head binding entirely.
  `define RTK_REF_WC_ONLY .*
  logic [7:0] sb_count_only;
  rtk_ref_table u_ref_wc_only (
    .clk(clk),
    .rst_n(rst_n),
    .count(sb_count_only),
    `RTK_REF_WC_ONLY
  );
  // Legacy non-ANSI `ref` formal, connected positionally across files.
  logic [31:0] sb_head_legacy;
  logic [7:0]  sb_count_legacy;
  rtk_ref_table_legacy u_ref_legacy (clk, sb_head_legacy, sb_count_legacy);

  // Multi-instance statement where every instance has a positional ref.
  logic [31:0] sb_head_mi_a, sb_head_mi_b;
  logic [7:0]  sb_count_mi_a, sb_count_mi_b;
  rtk_ref_table u_ref_mi_a (clk, rst_n, sb_head_mi_a, sb_count_mi_a),
                u_ref_mi_b (clk, rst_n, sb_head_mi_b, sb_count_mi_b);

  // Empty positional argument before the ref formal.
  logic [31:0] sb_head_empty;
  logic [7:0]  sb_count_empty;
  rtk_ref_table u_ref_empty (clk, , sb_head_empty, sb_count_empty);
  // Named form: .head is a cross-file mandatory ref port and must survive.
  rtk_ref_table u_ref (
    .clk(clk),
    .rst_n(rst_n),
    .head(sb_head),
    .count(sb_count)
  );

  // Ordered form: the ref formal position must survive even without a name.
  rtk_ref_table u_ref_pos (
    clk,
    rst_n,
    sb_head_pos,
    sb_count_pos
  );

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      warp_sel <= 4'd0;
      issue    <= 1'b0;
      pc       <= 32'd0;
    end else begin
      warp_sel <= warp_valid[3:0] ? 4'd1 : 4'd0;
      issue    <= |warp_valid;
      pc       <= pc_next;
    end
  end
endmodule
