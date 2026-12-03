`ifndef RTK_PKG_SV
`define RTK_PKG_SV
package rtk_pkg;
  parameter int RTK_DATA_W = 64;
  parameter int RTK_ADDR_W = 32;
  parameter int RTK_LANES  = 8;
  parameter int RTK_SM     = 4;

  typedef enum logic [2:0] {
    RTK_IDLE, RTK_FETCH, RTK_DECODE, RTK_EXEC, RTK_WB, RTK_STALL
  } rtk_state_e;

  typedef struct packed {
    logic [RTK_DATA_W-1:0] data;
    logic [7:0]            tag;
    logic                  valid;
  } rtk_req_t;

  function automatic logic [RTK_DATA_W-1:0] rtk_swap(logic [RTK_DATA_W-1:0] x);
    return {x[31:0], x[63:32]};
  endfunction
endpackage
`endif
