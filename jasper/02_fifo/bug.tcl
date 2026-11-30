# Hatalı FIFO + veri bütünlüğü, 12 çevrimle sınırlı: hata counterexample olarak çıkar.
set FILES  {fifo.sv top_bug.sv fifo_ctrl_props.sv fifo_data_props.sv bind_data.sv}
set TOP    top_bug
set STOPAT {u_fifo.u_fifo_data_props.f_pick}
set DEPTH  12
source common.tcl
