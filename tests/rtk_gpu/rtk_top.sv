`include "rtk_macros.svh"

module rtk_gpu_top;
  import rtk_pkg::*;

  logic clk;
  logic rst_n;
  logic enable;
  logic gated_clk;

  logic [RTK_LANES-1:0]              lane_valid [RTK_SM];
  logic [RTK_LANES-1:0][63:0]        a          [RTK_SM];
  logic [RTK_LANES-1:0][63:0]        b          [RTK_SM];
  logic [2:0]                        op         [RTK_SM];
  logic [RTK_LANES-1:0][63:0]        accum      [RTK_SM];
  logic [RTK_LANES-1:0]              done       [RTK_SM];
  logic [RTK_LANES-1:0][7:0]         flags      [RTK_SM];
  logic [31:0]                       pc         [RTK_SM];

  // Positional-instance side signals (kept separate to avoid multi-driver noise).
  logic [RTK_LANES-1:0]              p_lane_valid;
  logic [RTK_LANES-1:0][63:0]        p_a;
  logic [RTK_LANES-1:0][63:0]        p_b;
  logic [2:0]                        p_op;
  logic [RTK_LANES-1:0][63:0]        p_accum;
  logic [RTK_LANES-1:0]              p_done;
  logic [RTK_LANES-1:0][7:0]         p_flags;
  logic [31:0]                       p_pc;

  logic [31:0] hit_t;
  logic [31:0] hit_id;
  logic        hit_valid;
  logic [31:0] pixel_r;
  logic [31:0] pixel_g;
  logic [31:0] pixel_b;
  logic        scene_valid;
  logic [31:0] cluster_a_dout;
  logic [31:0] cluster_b_dout;
  logic        scene_valid_a;
  logic        scene_valid_b;
  logic        gated_clk2;

  logic [63:0] bank_rdata;
  logic [3:0]  bank_ready;

  logic [3:0]        noc_in_valid;
  logic [3:0][63:0]  noc_in_data;
  logic [3:0]        noc_in_ready;
  logic [3:0]        noc_out_valid;
  logic [3:0][63:0]  noc_out_data;
  logic [3:0]        noc_out_ready;

  rtk_axi_if    #(.ADDR_W(32), .DATA_W(64)) axi_bus    [RTK_SM-1:0] (clk, rst_n);
  rtk_mem_if    #(.ADDR_W(32), .DATA_W(64)) mem_bus    [RTK_SM-1:0] (clk);
  rtk_tensor_if #(.DATA_W(64), .LANES(8))   tensor_bus [RTK_SM-1:0] (clk);
  rtk_scene     #(.ID(0))                   scene_hub            (clk);

  genvar s;
  generate
    for (s = 0; s < RTK_SM; s++) begin : g_sm
      rtk_sm #(.ID(s), .LANES(RTK_LANES), .DATA_W(64)) u_sm (
        .clk(clk),
        .rst_n(rst_n),
        .axi(axi_bus[s]),
        .dmem(mem_bus[s]),
        .tensor(tensor_bus[s]),
        .lane_valid(lane_valid[s]),
        .a(a[s]),
        .b(b[s]),
        .op(op[s]),
        .accum(accum[s]),
        .done(done[s]),
        .flags(flags[s]),
        .pc(pc[s])
      );
    end
  endgenerate

  // Ordered/positional instance: interface args must survive, trailing data may go.
  rtk_sm #(.ID(1), .LANES(RTK_LANES), .DATA_W(64)) u_sm_pos (
    clk,
    rst_n,
    axi_bus[1],
    mem_bus[1],
    tensor_bus[1],
    p_lane_valid,
    p_a,
    p_b,
    p_op,
    p_accum,
    p_done,
    p_flags,
    p_pc
  );

  // Multiple instances in a single statement.
  rtk_lane #(.DATA_W(64), .ID(8)) u_ml0 (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[0][0]),
    .b(b[0][0]),
    .op(op[0]),
    .valid(lane_valid[0][0]),
    .accum_in(accum[0][0]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  ), u_ml1 (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[0][1]),
    .b(b[0][1]),
    .op(op[0]),
    .valid(lane_valid[0][1]),
    .accum_in(accum[0][1]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  // Instance array.
  rtk_lane #(.DATA_W(64), .ID(9)) u_lane_arr [1:0] (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[1][0]),
    .b(b[1][0]),
    .op(op[1]),
    .valid(lane_valid[1][0]),
    .accum_in(accum[1][0]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  // Data-only macro bundle + explicit ports.
  rtk_lane #(.DATA_W(64), .ID(10)) u_macro_lane (
    `RTK_LANE_DATA(a[2][0], b[2][0], op[2], lane_valid[2][0], accum[2][0]),
    .clk(clk),
    .rst_n(rst_n),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  // Object-like macro carrying a parameter override.
  rtk_lane `RTK_LANE_PARAMS u_macro_param (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[3][0]),
    .b(b[3][0]),
    .op(op[3]),
    .valid(lane_valid[3][0]),
    .accum_in(accum[3][0]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  rtk_rt_unit #(.TRACE_W(32)) u_rt (
    .clk(clk),
    .rst_n(rst_n),
    .scene_mem(mem_bus[0]),
    .cfg(axi_bus[0]),
    .tensor(tensor_bus[0]),
    .ray_origin_x(a[0][0][31:0]),
    .ray_origin_y(a[0][0][63:32]),
    .ray_origin_z(b[0][0][31:0]),
    .ray_dir_x(b[0][0][63:32]),
    .ray_dir_y(accum[0][0][31:0]),
    .ray_dir_z(accum[0][0][63:32]),
    .start(lane_valid[0][0]),
    .hit_t(hit_t),
    .hit_id(hit_id),
    .hit_valid(hit_valid),
    .pixel_r(pixel_r),
    .pixel_g(pixel_g),
    .pixel_b(pixel_b)
  );

  rtk_tensor_core #(.LANES(8)) u_tensor (
    .clk(clk),
    .rst_n(rst_n),
    .tif(tensor_bus[1]),
    .mem(mem_bus[1]),
    .clear(8'h00),
    .a(a[1]),
    .b(b[1]),
    .acc(),
    .sum_out(),
    .done()
  );

  rtk_l2_cache #(.BANKS(4), .ADDR_W(32), .DATA_W(64)) u_l2 (
    .clk(clk),
    .rst_n(rst_n),
    .upstream(mem_bus[2]),
    .cfg(axi_bus[2]),
    .bank_en(lane_valid[2][0]),
    .bank_we(4'hF),
    .bank_addr(a[2][0][31:0]),
    .bank_wdata(b[2][0]),
    .bank_rdata(bank_rdata),
    .bank_ready(bank_ready)
  );

  rtk_noc #(.PORTS(4), .W(64)) u_noc (
    .clk(clk),
    .rst_n(rst_n),
    .cfg(axi_bus[3]),
    .mem(mem_bus[3]),
    .in_valid(noc_in_valid),
    .in_data(noc_in_data),
    .in_ready(noc_in_ready),
    .out_valid(noc_out_valid),
    .out_data(noc_out_data),
    .out_ready(noc_out_ready)
  );


  // Interface type with no name marker: detection must rely on the type DB.
  rtk_scene_engine u_sceneEngine (
    .clk(clk),
    .rst_n(rst_n),
    .scene(scene_hub),
    .ray_id(hit_id),
    .scene_valid(scene_valid)
  );

  // Conditional compilation inside a port list: the remover must leave it alone.
  `define RTK_EXTRA_PORTS
  rtk_lane #(.DATA_W(64), .ID(12)) u_cond (
    .clk(clk),
    .rst_n(rst_n),
`ifdef RTK_EXTRA_PORTS
    .a(a[0][2]),
    .b(b[0][2]),
`endif
    .op(op[0]),
    .valid(lane_valid[0][2]),
    .accum_in(accum[0][2]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );
  `undef RTK_EXTRA_PORTS

  // Expression-valued connections, concatenations, and function calls.
  rtk_lane #(.DATA_W(64), .ID(14)) u_expr (
    .clk(clk),
    .rst_n(rst_n),
    .a({a[0][4][31:0], a[0][4][63:32]}),
    .b(rtk_pkg::rtk_swap(b[0][4])),
    .op(op[0] + 3'd1),
    .valid(lane_valid[0][4] & 1'b1),
    .accum_in(accum[0][4]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  // Instance with a distinct connection formatting style.
  rtk_lane #(.DATA_W(64), .ID(13)) u_trail (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[0][3]),
    .b(b[0][3]),
    .op(op[0]),
    .valid(lane_valid[0][3]),
    .accum_in(accum[0][3]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  rtk_cluster_a u_cluster_a (
    .clk(clk),
    .rst_n(rst_n),
    .din(hit_id),
    .dout(cluster_a_dout)
  );

  rtk_cluster_b u_cluster_b (
    .clk(clk),
    .rst_n(rst_n),
    .din(pixel_r),
    .dout(cluster_b_dout)
  );

  // Multi-instance statement with an interface argument in each instance.
  rtk_scene_engine u_se0 (
    clk,
    rst_n,
    scene_hub,
    hit_id,
    scene_valid_a
  ), u_se1 (
    clk,
    rst_n,
    scene_hub,
    pixel_r,
    scene_valid_b
  );

  // Attribute before a module instance.
  (* keep = "true" *) rtk_lane #(.DATA_W(64), .ID(15)) u_attr (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[0][5]),
    .b(b[0][5]),
    .op(op[0]),
    .valid(lane_valid[0][5]),
    .accum_in(accum[0][5]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  // Plain parameter override using the shorthand list form.
  rtk_lane #(64) u_noparen (
    .clk(clk),
    .rst_n(rst_n),
    .a(a[0][6]),
    .b(b[0][6]),
    .op(op[0]),
    .valid(lane_valid[0][6]),
    .accum_in(accum[0][6]),
    .accum_out(),
    .result(),
    .done(),
    .flags()
  );

  generate
    if (RTK_SM > 1) begin : g_if_lane
      rtk_lane #(.DATA_W(64), .ID(16)) u_genif (
        .clk(clk),
        .rst_n(rst_n),
        .a(a[0][7]),
        .b(b[0][7]),
        .op(op[0]),
        .valid(lane_valid[0][7]),
        .accum_in(accum[0][7]),
        .accum_out(),
        .result(),
        .done(),
        .flags()
      );
    end
    case (RTK_SM)
      4: begin : g_case_lane
        rtk_lane #(.DATA_W(64), .ID(17)) u_gen_case (
          .clk(clk),
          .rst_n(rst_n),
          .a(a[1][1]),
          .b(b[1][1]),
          .op(op[1]),
          .valid(lane_valid[1][1]),
          .accum_in(accum[1][1]),
          .accum_out(),
          .result(),
          .done(),
          .flags()
        );
      end
      default: begin : g_case_none
        // no instance in this branch
      end
    endcase
  endgenerate

  // Portless instance: nothing to remove, must not be mangled.
  rtk_tick u_tick ();

  // Wildcard connection: must stay untouched, otherwise compile breaks.
  rtk_power_ctrl u_pwr (.*);
  rtk_power_ctrl_extra u_pwr2 (.*, .gated_clk(gated_clk2), .test_mode(1'b0));

  // Bind: must be skipped by the remover.
  bind rtk_lane rtk_lane_monitor u_lane_mon (
    .clk(clk),
    .rst_n(rst_n),
    .valid(valid)
  );

  // Decoys that must never be treated as live instantiations.
  // rtk_lane u_fake_comment (.a(nope), .b(nope));
  /* rtk_mac u_fake_block (.a(nope), .b(nope)); */
  localparam string RTK_BANNER = "rtk_lane u_fake_string (.a(nope), .b(nope));";
endmodule
