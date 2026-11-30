# Ders 3 çözümleri (SymbiYosys)

Her sonuç `mutate.py` ile çalıştırılıp doğrulandı.

## 1. `ctrl` setinde yaşayan mutantlar

| Mutant | Neden yaşıyor | Onu yakalayacak property |
|---|---|---|
| M05: çıkış yanlış işaretçiden okunuyor | İşaretçiler ve sayaç doğru, sadece çıkan veri yanlış | Veri bütünlüğü (D1) |
| M06: yazılan veri ters çevriliyor | Aynı: kontrol yolu sağlam, veri bozuk | D1 |
| M07: veri yanlış adrese yazılıyor | Aynı | D1 |
| M10: doluyken okuma engelleniyor | İşaretçiler kendi içinde tutarlı kalıyor; FIFO sadece okumayı geciktiriyor | Spec'ten beslenen bir checker (D1'in `data` hali) ya da "boş değilse okuma kabul edilir" diyen bir property |
| M12: eşdeğer | Davranış değişmedi | Hiçbiri (doğru olan da bu) |

`data` setinde M05, M06, M07 ve M10'un hepsi D1 ile ölür.

## 2. M11 ve cover'lar

`ctrl` setinde M11'i öldüren tek şey cover'lardır:
```
M11  ÖLDÜ   hiç yazmıyor
            ulaşılamayan cover: cover (full);
            ulaşılamayan cover: cover (f_push && f_pop);
```
Hiç yazmayan bir FIFO hep boştur. Boşken iki işaretçi de sıfırda durur, sayaç 0'dır. C1, C2, C3'ün hepsi sağlanır. Cover'ları silseydin M11 **yaşardı** ve `ctrl` setinin skoru 7/13 olurdu. Ama daha kötüsü, hiç çalışmayan bir FIFO "doğrulandı" görünürdü.

**Ders:** Assertion'lar "kötü bir şey olmaz" der. "İyi şeyler de olur" demezler. Cover'lar ikinci yarıyı kontrol eder.

## 3. `data_rtl` ve M10

Hatayı görmezden gelen satırlar:
```systemverilog
wire f_push = push;
wire f_pop  = pop;
```
M10'da tasarımın `pop` sinyali doluyken 0 kalıyor. Checker `f_pop = pop` kullandığı için o da "okuma olmadı" diye düşünüyor ve izlenen elemanı hareket ettirmiyor. Tasarım ve checker aynı yanlışı paylaştığı için hiçbir şey bozulmuyor.

`data` setinde `f_pop = rd_en && !empty`: "FIFO boş değilse okuma kabul edilir". Doluyken okuma gelince checker izlenen elemanı ilerletiyor, tasarım ilerletmiyor. İzlenen eleman başa geldiğinde çıkışta hâlâ eski eleman duruyor ve D1 bozuluyor.

**Genel kural:** Checker, tasarımın neyi yapması **gerektiğini** spec'ten hesaplamalı. Tasarımın neyi **yaptığını** tasarımın kendisinden okursa, tasarımın hatasını da okur.

## 4. Kendi mutantın: `rd_ptr <= rd_ptr + 2'd2;`

Listeye şöyle eklenir:
```python
("M14", "okuma işaretçisi iki ilerliyor",
 "rd_ptr <= rd_ptr + 1'b1;", "rd_ptr <= rd_ptr + 2'd2;"),
```

| Set | Sonuç | Yakalayan |
|---|---|---|
| `ctrl` | ÖLDÜ | C2: FIFO boşaldığında işaretçiler eşit değil |
| `data_rtl` | ÖLDÜ | D1 |
| `data` | ÖLDÜ | D1 |

Bu mutant kontrol yolunu da bozduğu için her sette ölür.

## 5. Eşdeğerlik

- `make equiv M=M12`: **EŞDEĞER**. Toplama ve çıkarmanın sırası sonucu değiştirmez.
- `make equiv M=M10`: **EŞDEĞER DEĞİL**. Ayrışan izde FIFO önce 4 elemanla dolar. Doluyken bir okuma gelir. Orijinal FIFO okumayı kabul eder: bir sonraki çevrimde `full = 0` olur. Mutant okumayı reddeder: `full = 1` kalır. Miter'deki `assert (full_a == full_b)` bozulur.

Miter, bir mutantın eşdeğer olup olmadığını tahmin etmek yerine kanıtlamanın yoludur. Eşdeğer olmadığı kanıtlanan ama yaşayan her mutant, property setinde gerçek bir boşluk demektir.

## 6. 12/13 = tamamen doğrulandı mı?

Hayır. Bu skor şunları söyler:
- **Bu 13 mutant için** property setinde boşluk yok. Denemediğin bir hata türü (örneğin iki ardışık okumada ortaya çıkan bir zamanlama hatası) yine kaçabilir.
- BMC **10 çevrimle** sınırlı. Daha derinde ortaya çıkan bir hata bu analizde görünmez. Ders 2'deki gibi tam ispat (k-induction ya da PDR) bu sınırı kaldırır.
- Mutantlar **elle seçildi**. Gerçek araçlar yüzlerce mutantı otomatik üretir ve kodun her satırını dener.

Doğru cevap: "Mutation skoru, property setinin kalitesi için güçlü bir kanıttır ama tek başına yeterli değildir. Cover'lar, tam ispat ve spec'e dayalı checker'larla birlikte kullanılır."
