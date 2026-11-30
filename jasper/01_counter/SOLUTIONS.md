# Ders 1 çözümleri (JasperGold)

Bu çözümlerin mantığı, `oss/01_counter` kolunda SymbiYosys ile doğrulanan çözümlerle aynıdır (bkz. `../../oss/01_counter/SOLUTIONS.md`). Burada aynı property'lerin concurrent SVA yazımı var. Property'leri `counter_props.sv` içindeki modüle ekle.

## 1. Azaltma için assertion

```systemverilog
AST_dec_by_one: assert property (dec && !inc && count != 0 |=> count == $past(count) - 1);
```
`fixed.tcl` ile **proven** olmalı.

## 2. Sarmayı (wrap) yakalamak

```systemverilog
// MAX'tayken gelen artırma sayacı yerinden oynatmamalı.
AST_saturate_at_max: assert property (inc && !dec && count == MAX |=> count == MAX);
```

| Tasarım (MAX = 15) | Beklenen |
|---|---|
| Hatalı (`deep.tcl`) | **cex**: sarma yakalandı |
| Düzeltilmiş (`fixed.tcl`) | **proven** |

`MAX`'ı iki yerde değiştirmeyi unutma: `counter.sv` ve `top_fixed.sv` içindeki parametre. `counter_props.sv` değeri `bind` üzerinden tasarımdan alır.

MAX = 15'te `AST_vacuous` da **cex** verir: 12 artık ulaşılabilir ve baştan beri yanlış olan bu property ilk kez gerçekten kontrol edilir. Vacuity bu yanlışı MAX = 10'da gizliyordu.

**Ders:** `count <= MAX` gibi bir property, sınırı veri tipinin kendisi garanti ediyorsa (4 bit en fazla 15) hiçbir şeyi kontrol etmez. Davranışı doğrudan yazan property'ler daha güçlüdür.

## 3. Reset değeri hatası

Reset değeri 1 yapıldığında mevcut assertion'ların **hiçbiri** hatayı yakalamaz: değer MAX'tan küçük, artırma ve azaltma da doğru çalışıyor. Eksik olan, reset davranışını kontrol eden property'dir.

**Tuzak:** Şu yazım çalışmaz:
```systemverilog
AST_reset_value: assert property (rst |=> count == 0);   // YANLIŞ
```
`default disable iff (rst)` yüzünden, `rst` yüksekken property'nin değerlendirmesi iptal edilir. Ön koşul tam da `rst` olduğu için property hiçbir zaman kontrol edilmez: vacuous olur.

Doğrusu, bu property için disable koşulunu kaldırmak:
```systemverilog
AST_reset_value: assert property (disable iff (1'b0) rst |=> count == 0);
```

İkinci tuzak: Jasper'da `reset rst` komutu, analizin resetten sonraki durumdan başlamasını sağlar. Jasper'ın ispat sırasında `rst` girişini serbest bırakıp bırakmadığı ayarlara bağlıdır. `rst` hiç yükselmiyorsa bu property de vacuous olur. Bunu kontrol etmek için bir cover ekle:
```systemverilog
COV_reset_mid_run: cover property (disable iff (1'b0) rst);
```
Cover **unreachable** çıkarsa, reset değerini Jasper'da property yerine reset analiziyle kontrol etmek gerekir: resetten sonraki başlangıç durumunu (`count == 0`) Jasper'ın raporundan ya da GUI'de ilk çevrimden okursun.

**Ders:** Tasarıma bilerek hata koyup (bug injection) property'lerin yakalayıp yakalamadığına bakmak, property setindeki boşlukları gösterir. Ders 3 bu konuyu ayrıntılı işleyecek.

## 4. Counterexample'ı okumak

GUI'de `deep.tcl` çalıştıktan sonra property tablosunda `AST_never_above_max` satırına çift tıkla. Jasper, hatayı gösteren en kısa izi dalga formu olarak açar. `count`'un 10 olduğu çevrimde `inc = 1` ve `dec = 0`; bir sonraki çevrimde `count = 11` olur. İzin en kısa olması önemlidir: Jasper, hatayı mümkün olan en az çevrimde gösterir. Bu yüzden iz, resetten sonra her çevrimde artırma yapan bir dizidir.
