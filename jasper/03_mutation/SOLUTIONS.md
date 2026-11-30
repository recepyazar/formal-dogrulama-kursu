# Ders 3 çözümleri (JasperGold)

Bu çözümlerin mantığı, `oss/03_mutation` kolunda SymbiYosys ile doğrulanan sonuçlarla aynıdır (bkz. `../../oss/03_mutation/SOLUTIONS.md`).

## 1. Açık kaynak kolla karşılaştırma

Fark olmamalı: `ctrl` setinde M05, M06, M07, M10 ve M12 yaşar.

Eğer bir fark çıkarsa, en olası iki sebep:
- **Tam ispat ile BMC farkı.** Açık kaynak kol 10 çevrimlik BMC kullanıyor, Jasper tam ispat yapıyor. 10 çevrimden sonra ortaya çıkan bir hata Jasper'da ölür, açık kaynakta yaşar. Bu FIFO'da böyle bir mutant yok.
- **`get_status`'un döndürdüğü kelimeler.** Jasper bir property için "cex" ya da "unreachable" yerine farklı bir kelime döndürüyorsa script mutantı yaşıyor sanar. `runs/<set>/<mutant>/results.txt`'ye bakıp `mutate_jg.py` içindeki kontrolü güncelle.

## 2. M10 ve checker'ın beslendiği yer

`data_rtl` setinde M10 için bütün assertion'lar **proven**. Checker tasarımın iç `pop` sinyalini kullandığı için, tasarımın doluyken okumayı reddetmesini checker da "okuma olmadı" diye görür.

`bind_data.sv` ile (port'lardan beslenen checker) `AST_D1_data` **cex** verir. Counterexample'da:
1. FIFO 4 yazmayla dolar.
2. Doluyken `rd_en = 1` gelir.
3. Checker'a göre (spec) okuma kabul edildi, izlenen eleman bir öne geçti. Tasarım okumayı reddetti, `rd_data` hâlâ eski elemanı gösteriyor.
4. İzlenen eleman başa geldiğinde çıkışta farklı bir değer var: `AST_D1_data` bozulur.

## 3. Kendi mutantın

Örneğin açık kaynak çözümlerdeki mutant:
```python
("M14", "okuma işaretçisi iki ilerliyor",
 "rd_ptr <= rd_ptr + 1'b1;", "rd_ptr <= rd_ptr + 2'd2;"),
```
- `ctrl` setinde `AST_C2_empty_ptrs` cex verir: FIFO boşaldığında işaretçiler eşit değildir.
- `data` setlerinde `AST_D1_data` de cex verir.

Mutant listesi tek bir dosyada (`oss/03_mutation/mutate.py`) tutulduğu için, eklediğin mutant iki kolda da otomatik denenir.
