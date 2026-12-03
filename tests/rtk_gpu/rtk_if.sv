`ifndef RTK_IF_SV
`define RTK_IF_SV
interface rtk_axi_if #(
  parameter int ADDR_W = 32,
  parameter int DATA_W = 64
) (
  input logic clk,
  input logic rst_n
);
  logic [ADDR_W-1:0] awaddr;
  logic              awvalid;
  logic              awready;
  logic [DATA_W-1:0] wdata;
  logic              wvalid;
  logic              wready;
  logic [1:0]        bresp;
  logic              bvalid;
  logic              bready;
  logic [ADDR_W-1:0] araddr;
  logic              arvalid;
  logic              arready;
  logic [DATA_W-1:0] rdata;
  logic              rvalid;
  logic              rready;

  modport master (
    output awaddr, awvalid, wdata, wvalid, bready, araddr, arvalid, rready,
    input  awready, wready, bresp, bvalid, arready, rdata, rvalid
  );
  modport slave (
    input  awaddr, awvalid, wdata, wvalid, bready, araddr, arvalid, rready,
    output awready, wready, bresp, bvalid, arready, rdata, rvalid
  );
endinterface

interface rtk_mem_if #(
  parameter int ADDR_W = 32,
  parameter int DATA_W = 64
) (
  input logic clk
);
  logic [ADDR_W-1:0] addr;
  logic [DATA_W-1:0] wdata;
  logic [DATA_W-1:0] rdata;
  logic              we;
  logic              en;
  logic              ready;

  modport master (
    output addr, wdata, we, en,
    input  rdata, ready
  );
  modport slave (
    input  addr, wdata, we, en,
    output rdata, ready
  );
endinterface

interface rtk_tensor_if #(
  parameter int DATA_W = 64,
  parameter int LANES  = 8
) (
  input logic clk
);
  logic [LANES-1:0][DATA_W-1:0]    a;
  logic [LANES-1:0][DATA_W-1:0]    b;
  logic [LANES-1:0]                valid;
  logic [LANES-1:0][2*DATA_W-1:0]  result;
  logic [LANES-1:0]                done;

  modport master (
    output a, b, valid,
    input  result, done
  );
  modport slave (
    input  a, b, valid,
    output result, done
  );
endinterface
`endif
