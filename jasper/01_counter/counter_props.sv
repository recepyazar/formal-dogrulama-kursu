// counter.sv için property'ler; JasperGold / VC Formal'da kullanılan concurrent SVA yazımıyla.
// En alttaki bind bu modülü `counter`'ın her örneğine bağlar.
module counter_props #(
    parameter int MAX = 10
) (
    input logic       clk,
    input logic       rst,
    input logic       inc,
    input logic       dec,
    input logic [3:0] count
);

    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    // P1: sayaç hiçbir zaman MAX'ı geçmez.
    AST_never_above_max: assert property (count <= MAX);

    // P2: bir artırma sayacı tam bir artırır.
    AST_inc_by_one: assert property (inc && !dec && count != MAX |=> count == $past(count) + 1);

    // P3 (bilerek vacuous): ön koşul count == 12 hiç gerçekleşmez,
    // bu yüzden assertion hiç çalıştırılmadan "proven" olur.
    AST_vacuous: assert property (count == 12 |-> count != 12);

    // Cover'lar: ilginç durumlara ulaşılabildiğini göster.
    COV_reach_max: cover property (count == MAX);
    COV_reach_12:  cover property (count == 12);   // P3'ün ön koşulu; ulaşılamıyorsa P3 vacuous'tur

endmodule

bind counter counter_props #(.MAX(MAX)) u_counter_props (.*);
