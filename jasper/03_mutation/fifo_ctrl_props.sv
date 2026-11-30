// Kontrol property'leri (C1-C3) ve cover'lar. Cover'lar el sıkışmayı port'lardan hesaplar.
module fifo_ctrl_props #(
    parameter int AW = 2
) (
    input logic          clk,
    input logic          rst,
    input logic          wr_en,
    input logic          rd_en,
    input logic          full,
    input logic          empty,
    input logic [AW-1:0] wr_ptr,
    input logic [AW-1:0] rd_ptr,
    input logic [AW:0]   count
);
    localparam int DEPTH = 1 << AW;

    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    AST_C1_count_max:  assert property (count <= DEPTH);
    AST_C2_empty_ptrs: assert property (empty |-> wr_ptr == rd_ptr);
    AST_C3_full_ptrs:  assert property (full  |-> wr_ptr == rd_ptr);

    COV_full:     cover property (full);
    COV_push_pop: cover property ((wr_en && !full) && (rd_en && !empty));
endmodule

bind fifo fifo_ctrl_props #(.AW(AW)) u_fifo_ctrl_props (.*);
