module rtk_mem_user (
  input  logic         clk,
  input  logic         rst_n,
  rtk_mem_if.slave     mem,
  input  logic [31:0]  din,
  output logic [31:0]  dout
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      dout <= '0;
    end else begin
      dout <= din + mem.rdata[31:0];
    end
  end
endmodule

module rtk_cluster_a (
  input  logic         clk,
  input  logic         rst_n,
  input  logic [31:0]  din,
  output logic [31:0]  dout
);
  // Same interface instance name as cluster_b: clones must be scope-local.
  rtk_mem_if mem_link (clk);
  rtk_mem_user u_user (
    .clk(clk),
    .rst_n(rst_n),
    .mem(mem_link),
    .din(din),
    .dout(dout)
  );
endmodule

module rtk_cluster_b (
  input  logic         clk,
  input  logic         rst_n,
  input  logic [31:0]  din,
  output logic [31:0]  dout
);
  rtk_mem_if mem_link (clk);
  rtk_mem_user u_user (
    .clk(clk),
    .rst_n(rst_n),
    .mem(mem_link),
    .din(din),
    .dout(dout)
  );
endmodule
