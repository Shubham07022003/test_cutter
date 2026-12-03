module rtk_bvh_walker #(
  parameter int NODES = 16
) (
  input  logic          clk,
  input  logic          rst_n,
  input  logic [31:0]   ray_origin_x,
  input  logic [31:0]   ray_origin_y,
  input  logic [31:0]   ray_origin_z,
  input  logic [31:0]   ray_dir_x,
  input  logic [31:0]   ray_dir_y,
  input  logic [31:0]   ray_dir_z,
  input  logic          start,
  output logic [31:0]   hit_t,
  output logic [31:0]   hit_id,
  output logic          hit_valid
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      hit_t     <= '0;
      hit_id    <= '0;
      hit_valid <= 1'b0;
    end else begin
      hit_t     <= ray_origin_x + ray_dir_x;
      hit_id    <= ray_origin_y + ray_dir_y;
      hit_valid <= start;
    end
  end
endmodule

module rtk_ray_intersect #(
  parameter int W = 32
) (
  input  logic [W-1:0] a_x,
  input  logic [W-1:0] a_y,
  input  logic [W-1:0] a_z,
  input  logic [W-1:0] b_x,
  input  logic [W-1:0] b_y,
  input  logic [W-1:0] b_z,
  input  logic [W-1:0] c_x,
  input  logic [W-1:0] c_y,
  input  logic [W-1:0] c_z,
  output logic         hit,
  output logic [W-1:0] t
);
  assign hit = |(a_x ^ b_x ^ c_x);
  assign t   = a_y + b_y + c_y;
endmodule

module rtk_shader_core #(
  parameter int W = 32
) (
  input  logic         clk,
  input  logic         rst_n,
  input  logic [W-1:0] color_r,
  input  logic [W-1:0] color_g,
  input  logic [W-1:0] color_b,
  input  logic         shade_en,
  output logic [W-1:0] pixel_r,
  output logic [W-1:0] pixel_g,
  output logic [W-1:0] pixel_b
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pixel_r <= '0;
      pixel_g <= '0;
      pixel_b <= '0;
    end else if (shade_en) begin
      pixel_r <= color_r;
      pixel_g <= color_g;
      pixel_b <= color_b;
    end
  end
endmodule

module rtk_rt_unit #(
  parameter int TRACE_W = 32
) (
  input  logic               clk,
  input  logic               rst_n,
  rtk_mem_if.slave           scene_mem,
  rtk_axi_if.slave           cfg,
  rtk_tensor_if.master       tensor,
  input  logic [31:0]        ray_origin_x,
  input  logic [31:0]        ray_origin_y,
  input  logic [31:0]        ray_origin_z,
  input  logic [31:0]        ray_dir_x,
  input  logic [31:0]        ray_dir_y,
  input  logic [31:0]        ray_dir_z,
  input  logic               start,
  output logic [31:0]        hit_t,
  output logic [31:0]        hit_id,
  output logic               hit_valid,
  output logic [31:0]        pixel_r,
  output logic [31:0]        pixel_g,
  output logic [31:0]        pixel_b
);
  logic [31:0] t;
  logic        tri_hit;

  rtk_bvh_walker #(.NODES(16)) u_bvh (
    .clk(clk),
    .rst_n(rst_n),
    .ray_origin_x(ray_origin_x),
    .ray_origin_y(ray_origin_y),
    .ray_origin_z(ray_origin_z),
    .ray_dir_x(ray_dir_x),
    .ray_dir_y(ray_dir_y),
    .ray_dir_z(ray_dir_z),
    .start(start),
    .hit_t(hit_t),
    .hit_id(hit_id),
    .hit_valid(hit_valid)
  );

  rtk_ray_intersect #(.W(32)) u_tri (
    .a_x(ray_origin_x),
    .a_y(ray_origin_y),
    .a_z(ray_origin_z),
    .b_x(ray_dir_x),
    .b_y(ray_dir_y),
    .b_z(ray_dir_z),
    .c_x(32'd0),
    .c_y(32'd0),
    .c_z(32'd0),
    .hit(tri_hit),
    .t(t)
  );

  rtk_shader_core #(.W(32)) u_shader (
    .clk(clk),
    .rst_n(rst_n),
    .color_r(hit_id),
    .color_g(t),
    .color_b(ray_origin_z),
    .shade_en(hit_valid),
    .pixel_r(pixel_r),
    .pixel_g(pixel_g),
    .pixel_b(pixel_b)
  );

  assign scene_mem.ready = 1'b1;
  assign scene_mem.rdata = '0;
  assign cfg.awready = 1'b1;
  assign cfg.wready  = 1'b1;
  assign cfg.arready = 1'b1;
  assign cfg.bresp   = 2'b00;
  assign cfg.bvalid  = 1'b0;
  assign cfg.rdata   = '0;
  assign cfg.rvalid  = 1'b0;
  assign tensor.a     = '0;
  assign tensor.b     = '0;
  assign tensor.valid = '0;
endmodule
