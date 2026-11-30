// Veri bütünlüğü: izlenen eleman yöntemi (Ders 2).
// RTL_HANDSHAKE = 0: checker el sıkışmayı port'lardan ve spec'ten hesaplar (DOĞRU).
// RTL_HANDSHAKE = 1: checker tasarımın iç push/pop sinyallerini kullanır (KÖTÜ ÖRNEK).
// f_pick, Tcl'deki stopat komutuyla solver'a serbest bırakılır.
module fifo_data_props #(
    parameter int DW            = 8,
    parameter int AW            = 2,
    parameter bit RTL_HANDSHAKE = 0
) (
    input logic          clk,
    input logic          rst,
    input logic          wr_en,
    input logic          rd_en,
    input logic          full,
    input logic          empty,
    input logic          push,
    input logic          pop,
    input logic [DW-1:0] wr_data,
    input logic [DW-1:0] rd_data,
    input logic [AW:0]   count
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    wire f_push = RTL_HANDSHAKE ? push : (wr_en && !full);
    wire f_pop  = RTL_HANDSHAKE ? pop  : (rd_en && !empty);

    logic          f_pick;        // serbest bırakılır (stopat)
    logic          f_tracking;
    logic [DW-1:0] f_val;
    logic [AW:0]   f_ahead;

    always_ff @(posedge clk) begin
        if (rst)
            f_tracking <= 1'b0;
        else begin
            if (f_tracking && f_pop) begin
                if (f_ahead == 0) f_tracking <= 1'b0;
                else              f_ahead    <= f_ahead - 1'b1;
            end
            if (!f_tracking && f_push && f_pick) begin
                f_tracking <= 1'b1;
                f_val      <= wr_data;
                f_ahead    <= count - {{AW{1'b0}}, f_pop};
            end
        end
    end

    AST_D1_data:     assert property (f_tracking && f_ahead == 0 |-> rd_data == f_val);
    COV_tracked_out: cover property (f_tracking && f_ahead == 0 && f_pop);
endmodule
