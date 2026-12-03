`ifndef RTK_MACROS_SVH
`define RTK_MACROS_SVH
`define RTK_LANE_DATA(sig_a, sig_b, sig_op, sig_valid, sig_acc_in) \
  .a(sig_a), .b(sig_b), .op(sig_op), .valid(sig_valid), .accum_in(sig_acc_in)

`define RTK_LANE_PARAMS #(.DATA_W(64), .ID(0))
`endif
