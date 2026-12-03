module rtk_sram_bank #(
  parameter int ADDR_W = 32,
  parameter int DATA_W = 64
) (
  input  logic                clk,
  input  logic                en,
  input  logic                we,
  input  logic [ADDR_W-1:0]   addr,
  input  logic [DATA_W-1:0]   wdata,
  output logic [DATA_W-1:0]   rdata,
  output logic                ready
);
  always_ff @(posedge clk) begin
    if (en && we) begin
      rdata <= wdata + {32'd0, addr};
    end
  end
  assign ready = en;
endmodule

// Library-cell style stub: the remover must never touch standard-cell instances.
module DFFR_X1 (
  input  logic D,
  input  logic CK,
  input  logic RN,
  output logic Q
);
  always_ff @(posedge CK or negedge RN) begin
    if (!RN) Q <= 1'b0;
    else     Q <= D;
  end
endmodule

module rtk_l2_cache #(
  parameter int BANKS  = 4,
  parameter int ADDR_W = 32,
  parameter int DATA_W = 64
) (
  input  logic                clk,
  input  logic                rst_n,
  rtk_mem_if.slave            upstream,
  rtk_axi_if.slave            cfg,
  input  logic                bank_en,
  input  logic [BANKS-1:0]    bank_we,
  input  logic [ADDR_W-1:0]   bank_addr,
  input  logic [DATA_W-1:0]   bank_wdata,
  output logic [DATA_W-1:0]   bank_rdata,
  output logic [BANKS-1:0]    bank_ready
);
  genvar b;
  generate
    for (b = 0; b < BANKS; b++) begin : g_bank
      rtk_sram_bank #(.ADDR_W(ADDR_W), .DATA_W(DATA_W)) u_bank (
        .clk(clk),
        .en(bank_en),
        .we(bank_we[b]),
        .addr(bank_addr),
        .wdata(bank_wdata),
        .rdata(bank_rdata),
        .ready(bank_ready[b])
      );
    end
  endgenerate

  logic q;
  DFFR_X1 u_seq (
    .D(upstream.en),
    .CK(clk),
    .RN(rst_n),
    .Q(q)
  );

  assign upstream.rdata = {63'd0, q};
  assign upstream.ready = 1'b1;
  assign cfg.awready = 1'b1;
  assign cfg.wready  = 1'b1;
  assign cfg.arready = 1'b1;
  assign cfg.bresp   = 2'b00;
  assign cfg.bvalid  = 1'b0;
  assign cfg.rdata   = '0;
  assign cfg.rvalid  = 1'b0;
endmodule
