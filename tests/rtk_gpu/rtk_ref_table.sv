module rtk_ref_table (
  input  logic         clk,
  input  logic         rst_n,
  ref    logic [31:0]  head,
  output logic [7:0]   count
);
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      head  <= 32'd0;
      count <= 8'd0;
    end else begin
      head  <= head + 32'd1;
      count <= count + 8'd1;
    end
  end
endmodule

// Legacy non-ANSI header: the `ref` direction lives in the body, not the
// header. Cross-file detection must still keep this formal connected.
module rtk_ref_table_legacy (clk, head, count);
  input  logic        clk;
  ref    logic [31:0] head;
  output logic [7:0]  count;

  always_ff @(posedge clk) begin
    head  <= head + 32'd1;
    count <= count + 8'd1;
  end
endmodule