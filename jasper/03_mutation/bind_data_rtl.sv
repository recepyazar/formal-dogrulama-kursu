// Veri checker'ı, el sıkışma tasarımın iç sinyallerinden (KÖTÜ ÖRNEK).
bind fifo fifo_data_props #(.DW(DW), .AW(AW), .RTL_HANDSHAKE(1)) u_fifo_data_props (.*);
