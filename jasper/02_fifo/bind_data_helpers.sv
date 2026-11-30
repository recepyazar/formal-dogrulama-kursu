// Veri bütünlüğü kontrolünü H2 ve H3 yardımcılarıyla bağlar.
bind fifo fifo_data_props #(.DW(DW), .AW(AW), .HELPERS(1)) u_fifo_data_props (.*);
