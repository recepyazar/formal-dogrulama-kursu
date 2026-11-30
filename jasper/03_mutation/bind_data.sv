// Veri checker'ı, el sıkışma port'lardan (spec'ten).
bind fifo fifo_data_props #(.DW(DW), .AW(AW), .RTL_HANDSHAKE(0)) u_fifo_data_props (.*);
