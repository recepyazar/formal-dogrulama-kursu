# Ders 1 çözümleri (SymbiYosys)

Her çözüm SymbiYosys ile çalıştırılıp doğrulandı. Assertion'ları `counter.sv` içindeki property bloğuna (`always_ff @(posedge clk) if (f_past_valid) begin ... end`) ekle.

## 1. Hatayı yakalayan en küçük derinlik

Log, hatanın **13. adımda** çıktığını söyler (`failed assertion ... step 13`). SymbiYosys'te adımlar 0'dan sayılır ve `depth N`, 0 ile N-1 arasındaki adımları inceler. Bu yüzden:

| Derinlik | Sonuç |
|---|---|
| 13 | PASS (hata görünmüyor) |
| **14** | **FAIL** (hata yakalanıyor) |

Neden bu kadar derin: hata ancak bir reset ve arka arkaya en az 11 artırmadan sonra (0'dan 11'e) oluşabiliyor. Daha kısa hiçbir giriş dizisi sayacı MAX'ın üstüne çıkaramaz, bu yüzden kısa derinlikte hata görünmez.

**Mülakat cevabı:** "Derinliği, tasarımın ilgili durumlarına ulaşmak için gereken çevrim sayısına göre seçerim. Bunu cover'larla ölçerim: en derin cover kaçıncı adımda ulaşılıyorsa, derinlik ondan büyük olmalı. Emin olamıyorsam tam ispata (k-induction) geçerim."

## 2. Azaltma için assertion

```systemverilog
// Bir azaltma sayacı tam bir eksiltir.
if (!$past(rst) && $past(dec) && !$past(inc) && $past(count) != 0)
    assert (count == $past(count) - 1);
```
Düzeltilmiş tasarımda `mode prove` ile **PASS**.

Concurrent SVA karşılığı:
```systemverilog
assert property (@(posedge clk) disable iff (rst)
    dec && !inc && count != 0 |=> count == $past(count) - 1);
```

## 3. Sarmayı (wrap) yakalamak

`MAX = 15` iken hatalı tasarım `count == 15`'te artırma gelince 0'a sarar. P1 (`count <= 15`) bunu göremez. Doğrudan "doygunluk" davranışını kontrol eden bir assertion gerekir:

```systemverilog
// MAX'tayken gelen artırma sayacı yerinden oynatmamalı.
if (!$past(rst) && $past(inc) && !$past(dec) && $past(count) == MAX)
    assert (count == MAX);
```

| Tasarım (MAX = 15, P3 silinmiş) | Sonuç |
|---|---|
| Hatalı | **FAIL**: sarma yakalandı |
| Düzeltilmiş, `mode prove` | **PASS** |

**Ders:** "Değer hiç sınırı aşmıyor" (P1) gibi bir property, sınırı veri tipinin kendisi garanti ediyorsa hiçbir şeyi kontrol etmez. Davranışı (bu durumda ne olmalı?) doğrudan yazan property'ler daha güçlüdür.

## 4. Reset değeri hatası

Reset değeri 1 yapıldığında (`count <= 4'd1;`) düzeltilmiş tasarımdaki **hiçbir assertion hatayı yakalamaz**, BMC PASS verir:
- P1: 1, MAX'tan küçük, sorun yok.
- P2 ve alıştırma 2'nin assertion'ı: Artırma ve azaltmanın kendisi doğru çalışıyor.

Eksik olan, reset davranışının kendisini kontrol eden property'dir:

```systemverilog
// Resetten sonraki çevrimde sayaç sıfır olmalı.
if ($past(rst))
    assert (count == 0);
```

| Tasarım | Sonuç |
|---|---|
| Reset değeri 1, bu assertion yok | PASS (hata kaçıyor) |
| Reset değeri 1, bu assertion var | **FAIL**: hata yakalandı |
| Doğru reset, bu assertion var, `mode prove` | **PASS** |

Concurrent SVA'da dikkat: `default disable iff (rst)` kullanıyorsan bu property reset sırasında devre dışı kalır ve hiç kontrol edilmez (vacuous olur). Bunu engellemek için disable koşulunu bu property için kaldır:
```systemverilog
assert property (@(posedge clk) disable iff (1'b0) rst |=> count == 0);
```

**Ders:** Bu, bug injection'ın (mutation testing) ta kendisi. Tasarıma bilerek bir hata koyup property'lerin yakalayıp yakalamadığına bakmak, property setindeki boşlukları gösterir. Ders 3 bu konuyu ayrıntılı işleyecek.
