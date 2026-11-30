// Ders 1 (JasperGold): oss/01_counter'daki doymalı yukarı/aşağı sayacın aynısı.
// Burada sadece RTL var; property'ler counter_props.sv içinde ve `bind` ile bağlanıyor.
//
// BUGGY = 1 (varsayılan) bilerek bırakılmış hatayı korur: sayaç MAX'ı geçebilir.
// top_fixed.sv sayacı BUGGY = 0 ile kullanır.
module counter #(
    parameter int MAX   = 10,
    parameter bit BUGGY = 1
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       inc,
    input  logic       dec,
    output logic [3:0] count
);

    wire can_inc = BUGGY ? (count <= MAX)    // HATA: count == MAX iken de artırıyor
                         : (count != MAX);

    always_ff @(posedge clk) begin
        if (rst)
            count <= '0;
        else if (inc && !dec && can_inc)
            count <= count + 1'b1;
        else if (dec && !inc && count != 0)
            count <= count - 1'b1;
    end

endmodule
