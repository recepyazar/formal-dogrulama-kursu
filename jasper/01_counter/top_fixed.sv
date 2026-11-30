// "fixed" koşusunun üst modülü: hatası giderilmiş aynı sayaç.
module top_fixed (
    input  logic       clk,
    input  logic       rst,
    input  logic       inc,
    input  logic       dec,
    output logic [3:0] count
);
    counter #(.MAX(10), .BUGGY(0)) u_counter (.*);
endmodule
