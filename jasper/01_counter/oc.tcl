# Hatalı tasarım + aşırı kısıtlanmış ortam: assertion'lar geçer, MAX cover'ına ulaşılamaz.
set FILES {counter.sv counter_props.sv overc.sv}
set TOP   counter
set DEPTH 0
source common.tcl
