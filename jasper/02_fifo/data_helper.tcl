# Veri bütünlüğü (D1) + H1 + H2 + H3.
set FILES  {fifo.sv fifo_ctrl_props.sv fifo_helper_ctrl.sv fifo_data_props.sv bind_data_helpers.sv}
set TOP    fifo
set STOPAT {u_fifo_data_props.f_pick}
set DEPTH  0
source common.tcl
