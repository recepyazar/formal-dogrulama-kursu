// Kontrol property'leri ve cover'lar. bind, port'ları FIFO'nun iç sinyallerine adlarıyla bağlar.
module fifo_ctrl_props #(
    parameter int AW = 2
) (
    input logic          clk,
    input logic          rst,
    input logic          push,
    input logic          pop,
    input logic          full,
    input logic          empty,
    input logic [AW-1:0] wr_ptr,
    input logic [AW-1:0] rd_ptr,
    input logic [AW:0]   count
);
    localparam int DEPTH = 1 << AW;

    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    AST_count_max:   assert property (count <= DEPTH);                 // C1
    AST_empty_ptrs:  assert property (empty |-> wr_ptr == rd_ptr);     // C2
    AST_full_ptrs:   assert property (full  |-> wr_ptr == rd_ptr);     // C3

    COV_full:        cover property (full);
    COV_push_pop:    cover property (push && pop);
endmodule

bind fifo fifo_ctrl_props #(.AW(AW)) u_fifo_ctrl_props (.*);
