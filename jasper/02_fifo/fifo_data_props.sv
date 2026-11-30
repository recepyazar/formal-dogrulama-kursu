// Veri bütünlüğü: "izlenen eleman" yöntemi.
// f_pick serbest bir giriştir: Tcl'deki `stopat` komutu onu solver'a bırakır, böylece solver
// push edilen herhangi bir elemanı izlemeyi seçebilir. Solver her elemanı seçebildiği için
// D1 bütün elemanlar için sıra ve veri doğruluğunu kanıtlar.
// HELPERS = 1 olursa H2 ve H3 yardımcı invariant'ları da eklenir.
module fifo_data_props #(
    parameter int DW      = 8,
    parameter int AW      = 2,
    parameter bit HELPERS = 0
) (
    input logic          clk,
    input logic          rst,
    input logic          push,
    input logic          pop,
    input logic [DW-1:0] wr_data,
    input logic [DW-1:0] rd_data,
    input logic [AW-1:0] rd_ptr,
    input logic [AW:0]   count,
    input logic [DW-1:0] mem [1 << AW]
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    logic          f_pick;        // serbest bırakılır (stopat)
    logic          f_tracking;
    logic [DW-1:0] f_val;
    logic [AW:0]   f_ahead;

    always_ff @(posedge clk) begin
        if (rst)
            f_tracking <= 1'b0;
        else begin
            if (f_tracking && pop) begin
                if (f_ahead == 0) f_tracking <= 1'b0;          // izlenen eleman çıktı
                else              f_ahead    <= f_ahead - 1'b1;
            end
            if (!f_tracking && push && f_pick) begin
                f_tracking <= 1'b1;
                f_val      <= wr_data;
                f_ahead    <= count - {{AW{1'b0}}, pop};     // bu çevrimde çıkan eleman öne sayılmaz
            end
        end
    end

    // D1: izlenen eleman baştayken çıkışta onun değeri görünür.
    AST_D1_data: assert property (f_tracking && f_ahead == 0 |-> rd_data == f_val);
    COV_tracked_out: cover property (f_tracking && f_ahead == 0 && pop);

    if (HELPERS) begin : g_helpers
        // H2: izlenen eleman FIFO'nun içindedir.
        AST_H2_inside: assert property (f_tracking |-> f_ahead < count);
        // H3: izlenen elemanın değeri bellekte olması gereken yerde durur.
        AST_H3_in_mem: assert property (f_tracking |-> mem[rd_ptr + f_ahead[AW-1:0]] == f_val);
    end
endmodule
