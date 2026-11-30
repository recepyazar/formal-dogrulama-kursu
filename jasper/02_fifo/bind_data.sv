// Veri bütünlüğü kontrolünü yardımcısız bağlar.
bind fifo fifo_data_props #(.DW(DW), .AW(AW), .HELPERS(0)) u_fifo_data_props (.*);
