# Ders 2'nin ortak JasperGold akışı. Her koşu script'i bunu çağırmadan önce şunları ayarlar:
#   FILES   - analiz edilecek SystemVerilog dosyaları
#   TOP     - üst modül
#   STOPAT  - solver'a serbest bırakılacak sinyaller (izlenen eleman seçimi için)
#   DEPTH   - bounded koşu için en fazla iz uzunluğu; 0 = sınırsız (tam ispat)
clear -all
analyze -sv12 {*}$FILES
elaborate -top $TOP
clock clk
reset rst
foreach sig $STOPAT {
    stopat $sig
}
if {$DEPTH > 0} {
    set_max_trace_length $DEPTH
}
prove -all
report -summary
