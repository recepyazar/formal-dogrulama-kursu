// "bug" koşusunun üst modülü: hatalı FIFO.
module top_bug (
    input  logic       clk,
    input  logic       rst,
    input  logic       wr_en,
    input  logic [7:0] wr_data,
    input  logic       rd_en,
    output logic [7:0] rd_data,
    output logic       full,
    output logic       empty
);
    fifo #(.DW(8), .AW(2), .BUGGY(1)) u_fifo (.*);
endmodule
