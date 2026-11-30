// Ders 1: doymalı (saturating) bir yukarı/aşağı sayaç.
//
// Varsayılan hali bilerek hatalıdır: sayaç MAX'ı geçebilir (bir eksik/bir fazla hatası).
// counter.sby'nin kullandığı define'lar:
//   FIX     - düzeltilmiş tasarım
//   OVERC   - aşırı kısıtlanmış ortam (inc'in hiç gelmediğini varsayar)
module counter #(
    parameter int MAX = 10
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       inc,
    input  logic       dec,
    output logic [3:0] count
);

`ifdef FIX
    wire can_inc = (count != MAX);
`else
    wire can_inc = (count <= MAX);   // HATA: count == MAX iken de artırıyor
`endif

    always_ff @(posedge clk) begin
        if (rst)
            count <= '0;
        else if (inc && !dec && can_inc)
            count <= count + 1'b1;
        else if (dec && !inc && count != 0)
            count <= count - 1'b1;
    end

`ifdef FORMAL
    // ---- Ortam ---------------------------------------------------------------
    // f_past_valid sadece ilk çevrimde 0'dır; 1 olduğunda $past() anlamlıdır.
    logic f_past_valid = 1'b0;
    always_ff @(posedge clk) f_past_valid <= 1'b1;

    // Resetle başla: ilk çevrimde rst yüksek olmalı.
    always_comb if (!f_past_valid) assume (rst);

`ifdef OVERC
    // Aşırı kısıt: "zararsız görünen" bu varsayım bütün artırmaları ortadan kaldırır.
    always_comb assume (!inc);
`endif

    // ---- Property'ler ----------------------------------------------------------
    // Her kontrol f_past_valid ile korunur: ilk çevrimde register hâlâ rastgele bir
    // değer taşır, çünkü reset ancak ilk saat kenarında etki eder.
    always_ff @(posedge clk) if (f_past_valid) begin
        // P1: sayaç hiçbir zaman MAX'ı geçmez.
        assert (count <= MAX);

        // P2: bir artırma sayacı tam bir artırır.
        if (!$past(rst) && $past(inc) && !$past(dec) && $past(count) != MAX)
            assert (count == $past(count) + 1);

        // P3 (bilerek vacuous): ön koşul count == 12 hiç gerçekleşmez,
        // bu yüzden bu assertion hiç kontrol edilmeden "geçer".
        if (count == 12)
            assert (count != 12);
    end

    // ---- Cover'lar: ilginç durumlara ulaşılabildiğini göster --------------------
    always_ff @(posedge clk) if (f_past_valid) begin
        cover (count == MAX);   // sayaç tepeye ulaşabiliyor mu?
        cover (count == 12);    // P3'ün ön koşulu; ulaşılamıyorsa P3 vacuous'tur
    end
`endif

endmodule
