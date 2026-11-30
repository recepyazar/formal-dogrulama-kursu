// Yardımcı invariant H1: işaretçilerin farkı eleman sayısına eşittir (2**AW modunda).
module fifo_helper_ctrl #(
    parameter int AW = 2
) (
    input logic          clk,
    input logic          rst,
    input logic [AW-1:0] wr_ptr,
    input logic [AW-1:0] rd_ptr,
    input logic [AW:0]   count
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    AST_H1_ptr_count: assert property (count[AW-1:0] == wr_ptr - rd_ptr);
endmodule

bind fifo fifo_helper_ctrl #(.AW(AW)) u_fifo_helper_ctrl (.*);
