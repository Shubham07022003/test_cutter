interface rtk_scene #(
  parameter int ID = 0
) (
  input logic clk
);
  logic [31:0] ray_id;
  logic        ray_valid;
  logic [31:0] hit_id;
  logic        hit_valid;

  modport master (
    output ray_id, ray_valid,
    input  hit_id, hit_valid
  );
  modport slave (
    input  ray_id, ray_valid,
    output hit_id, hit_valid
  );
endinterface

module rtk_scene_engine (
  input  logic         clk,
  input  logic         rst_n,
  rtk_scene.slave      scene,
  input  logic [31:0]  ray_id,
  output logic         scene_valid
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      scene_valid <= 1'b0;
    end else begin
      scene_valid <= |ray_id;
    end
  end
endmodule
