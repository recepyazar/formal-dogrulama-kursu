# Ders 1: assert / assume / cover, BMC derinliği, vacuity, over-constraint

**Araç:** SymbiYosys · **Süre:** 1–2 saat · **Ön koşul:** Kök klasördeki `README.md`'de anlatılan kurulum

## Çalıştırma

```
source ~/tools/oss-cad-suite/environment   # kurulum klasörün farklıysa ona göre değiştir
make              # altı koşunun hepsi ve sonuç tablosu
make deep         # tek bir koşu ve özeti
make clean        # koşu klasörlerini siler
```

## Dosyalar

| Dosya | İçerik |
|---|---|
| `counter.sv` | Tasarım ve property'ler (`ifdef FORMAL` bloğu içinde) |
| `counter.sby` | SymbiYosys ayarları: altı koşu (task) |
| `Makefile` | Koşuları çalıştırıp sonuç tablosunu basar |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Tasarım

0 ile `MAX = 10` arasında sayan, doymalı (saturating) bir sayaç. `inc` bir artırır, `dec` bir azaltır, `rst` sıfırlar.

Varsayılan hali **bilerek hatalı**: `MAX`'tayken de artıyor ve 11'e çıkabiliyor. Doğru hali `-DFIX` ile derlenir. Dosyadaki property'ler:

| Ad | Ne kontrol ediyor |
|---|---|
| P1 | Sayaç hiçbir zaman `MAX`'ı geçmez. |
| P2 | Bir artırma sayacı tam bir artırır. |
| P3 | **Bilerek vacuous:** ön koşulu (`count == 12`) hiç gerçekleşmez, dolayısıyla hiçbir şey kontrol etmez. |
| cover | `count == MAX` ve `count == 12` durumlarına ulaşılabiliyor mu? |

## Simülasyon ile formal arasındaki fark

- **Simülasyon:** Senin yazdığın girişlerle tasarımı çalıştırır. Bulamadığın senaryoyu test etmemiş olursun.
- **Formal:** Girişleri sen vermezsin. Solver, kurallara uyan **bütün** giriş dizilerini matematiksel olarak dener ve assertion'ı bozan bir dizi arar. Bulursa sana o diziyi verir: buna **counterexample (CEX)** denir.

| İfade | Anlamı | UVM'deki karşılığı |
|---|---|---|
| `assert` | Bu her zaman doğru olmalı. Bozan bir dizi bul. | Scoreboard / checker |
| `assume` | Girişler bu kurala uyar. Bunun dışını deneme. | Sequence / constraint |
| `cover` | Bu duruma ulaşılabildiğini göster. | Functional coverage |

Bu derste open-source Yosys'in desteklediği "immediate" yazımı kullanılıyor (`always_ff` içinde `assert`). JasperGold ve VC Formal'da aynı özellik concurrent SVA ile yazılır. Mülakatta bu yazımı bil:

```systemverilog
// P2'nin endüstri yazımı
assert property (@(posedge clk) disable iff (rst)
    inc && !dec && count != MAX |=> count == $past(count) + 1);
```
Aynı dersin concurrent SVA ve JasperGold ile hazırlanmış hali: `../../jasper/01_counter`.

## Altı koşu

Çalıştırmadan önce her koşunun sonucunu tahmin etmeye çalış.

| Koşu | Ne | Sonuç | Ders |
|---|---|---|---|
| `shallow` | Hatalı tasarım, derinlik 5 | **PASS** | Yanıltıcı! Hata 13. çevrimde ortaya çıkıyor; 5 çevrimde görünmüyor. |
| `deep` | Hatalı tasarım, derinlik 20 | **FAIL** (13. adım) | Sayaç 10'dan 11'e çıkıyor. CEX: `counter_deep/engine_0/trace.vcd` |
| `proof` | Düzeltilmiş tasarım, sınırsız ispat | **PASS** | k-induction ile *her* derinlik için ispat. |
| `reach` | Düzeltilmiş tasarım, cover | **FAIL**: `count==MAX` 12. adımda ulaşıldı, `count==12` **ulaşılamadı** | P3 vacuous: hiç kontrol edilmeden "geçiyor". |
| `oc_bmc` | Hatalı tasarım + `assume(!inc)` | **PASS** | Yanıltıcı! Ortam aşırı kısıtlı, hatayı tetikleyen giriş yasaklanmış. |
| `oc_cov` | Aynı ortam, cover | **FAIL**: `count==MAX` **ulaşılamadı** | Cover over-constraint'i yakaladı. |

Cover modunda FAIL, "en az bir cover'a ulaşılamadı" demektir. Ayrıntı için `make reach` ya da `make oc_cov`.

Counterexample'ı görmek için: `gtkwave counter_deep/engine_0/trace.vcd`. Sinyalleri sol panelden sürükleyip `count` değerinin 10'dan 11'e geçtiği çevrimi bul.

## Mülakat için çıkarılacak dersler

1. **BMC derinliği (proof depth).** BMC (Bounded Model Checking) "ilk N çevrimde hata yok" der, fazlasını değil. `shallow` PASS ama tasarım hatalı. Derinlik, en derin ilginç durumu (burada sayaç 0'dan 10'a: 11+ çevrim) kapsayacak kadar olmalı. Yetmezse ya derinliği artırırsın ya da sınırsız ispata (k-induction) geçersin.
2. **Bounded ile full proof farkı.** `mode bmc` sınırlı bir sonuç verir. `mode prove` (k-induction) sınırsız bir ispattır. Ticari araçlar bunu "bounded proof N cycles" ile "proven" diye ayırır.
3. **Vacuity.** Bir assertion'ın ön koşulu (`|->` solundaki kısım, burada `count == 12`) hiç gerçekleşmiyorsa, assertion hiçbir şey kontrol etmeden PASS olur. **Çözüm:** Her önemli assertion'ın ön koşuluna bir `cover` yaz. Cover ulaşılamazsa assertion vacuous'tur. JasperGold bunu otomatik raporlar.
4. **Over-constraint.** Fazla ya da yanlış bir `assume`, gerçek girişleri de yasaklar. Her şey PASS olur ama boş yere. **Çözüm:** Önemli durumlar için cover'lar yaz. Bir de assumption'ları tek tek kaldırıp sonucun nasıl değiştiğine bak. `oc_bmc` PASS iken `oc_cov`'un FAIL olması tam bu durum.
5. **Reset / başlangıç durumu.** İlk çevrimde register'lar rastgele değer taşır, çünkü reset ancak ilk saat kenarında etki eder. Assertion'ları resetten sonrasına kısıtla (`f_past_valid` ya da SVA'da `disable iff (rst)`). Bunu yapmazsan sahte FAIL alırsın.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`. Her alıştırma için `counter.sv`'yi değiştir, sonra ilgili koşuyu çalıştır. Değişiklikleri geri almak için dosyanın bir kopyasını sakla.

1. `counter_deep/logfile.txt` içinde hatanın kaçıncı adımda çıktığını bul. `shallow` koşusunun derinliğini (`counter.sby` içinde `shallow: depth 5`) kaça çıkarırsan hatayı yakalar? Dene.
2. `dec` için P2'ye benzer bir assertion yaz: bir azaltma sayacı tam bir eksiltir.
3. **Vacuity'nin gizlediği hata ve zayıf property tuzağı:** `MAX`'ı 15 yap ve `deep` koşusunu çalıştır.
   - **Önce P3 FAIL verir.** 12 artık ulaşılabilir olduğu için, baştan beri yanlış olan P3 ilk kez gerçekten kontrol ediliyor. MAX=10'da vacuity bu yanlışı gizliyordu.
   - **Sonra P3'ü sil ve tekrar çalıştır: PASS.** Oysa hatalı tasarım şimdi 15'ten 0'a sarıyor (wrap). P1 (`count <= 15`) bunu yakalayamıyor, çünkü 4 bitlik bir sayaç zaten hep 15 veya altındadır.
   - **Görev:** Bu sarmayı yakalayan bir assertion yaz. İpucu: `count == MAX` iken `inc` gelirse ne olmalı?
4. Reset değerini bozarak kendi hatanı enjekte et (`count <= '0;` yerine `count <= 4'd1;`) ve düzeltilmiş tasarımla (`-DFIX`) `deep` benzeri bir BMC koşusu yap. Hangi assertion yakalıyor? Hiçbiri yakalamıyorsa, eksik olan property'yi yaz.
