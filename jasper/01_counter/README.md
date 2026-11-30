# Ders 1 (JasperGold): aynı sayaç, endüstri araçlarıyla

**Araç:** JasperGold · **Süre:** 1 saat · **Ön koşul:** `../../oss/01_counter` dersi (kavramlar orada anlatılıyor), Jasper lisansı olan bir sunucu

Bu ders `oss/01_counter` ile aynı tasarım ve aynı kavramlar. Farklar şunlar:
- Assertion'lar **concurrent SVA** ile yazılı ve ayrı bir dosyada duruyor (`counter_props.sv`). Tasarıma `bind` ile bağlanıyor. Gerçek projelerde de böyle yapılır: RTL'e dokunmadan property eklenir.
- Koşuları Jasper **Tcl** script'leri yönetiyor.

> Bu dosyalar Jasper'da henüz çalıştırılmadı; SystemVerilog sözdizimi Verilator ile kontrol edildi. Bir Tcl komutu sunucundaki Jasper sürümünde hata verirse, hata mesajına ve Jasper'ın kendi yardımına (`help <komut>`) göre küçük bir düzeltme gerekebilir.

## Çalıştırma

```
cd jasper/01_counter
jg -batch deep.tcl        # konsolda çalıştırır, özeti yazar
jg deep.tcl               # GUI'de açar: property tablosu ve counterexample dalga formu
```
Jasper'ı başlatma komutu ve lisans ayarı sunucuya göre değişir (örneğin önce `module load jasper`). Sunucunun kurulum notuna bak.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `counter.sv` | Sadece RTL. `BUGGY = 1` (varsayılan) bilerek hatalı hali, `BUGGY = 0` düzeltilmiş hali |
| `counter_props.sv` | Property modülü (concurrent SVA) ve onu tasarıma bağlayan `bind` |
| `top_fixed.sv` | Sayacı `BUGGY = 0` ile kullanan üst modül |
| `overc.sv` | Over-constraint gösterimi için hatalı bir `assume` ve `bind` |
| `common.tcl` | Ortak Jasper akışı: analyze, elaborate, clock, reset, prove, report |
| `shallow.tcl`, `deep.tcl`, `fixed.tcl`, `oc.tcl` | Dört koşu; her biri `common.tcl`'i kendi ayarlarıyla çağırır |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Property'ler

```systemverilog
default clocking cb @(posedge clk); endclocking
default disable iff (rst);

AST_never_above_max: assert property (count <= MAX);                                     // P1
AST_inc_by_one:      assert property (inc && !dec && count != MAX |=> count == $past(count) + 1); // P2
AST_vacuous:         assert property (count == 12 |-> count != 12);                      // P3, bilerek vacuous
COV_reach_max:       cover  property (count == MAX);
COV_reach_12:        cover  property (count == 12);
```

- `default clocking` her property'ye saati, `default disable iff (rst)` reset sırasında property'lerin devre dışı kalmasını ekler. Her satıra ayrı ayrı yazmak gerekmez.
- `|->` aynı çevrimde, `|=>` bir sonraki çevrimde kontrol eder.
- Property'lere `AST_`, `ASM_`, `COV_` gibi önekli adlar vermek yaygın bir alışkanlıktır. Rapor okurken çok işe yarar.

## Dört koşu ve beklenen sonuçlar

Çalıştırmadan önce tahmin et.

| Koşu | Ne | Beklenen sonuç | Ders |
|---|---|---|---|
| `shallow.tcl` | Hatalı tasarım, en fazla 5 çevrim | Assertion'lar **undetermined** (bounded proof, 5 çevrim) | Hata 13. çevrimde; 5 çevrimde görünmüyor. Bounded sonuç bir ispat değildir. |
| `deep.tcl` | Hatalı tasarım, en fazla 20 çevrim | `AST_never_above_max` **cex** | Jasper bir counterexample buluyor; GUI'de sayacın 10'dan 11'e çıktığı dalga formunu gör. |
| `fixed.tcl` | Düzeltilmiş tasarım, sınırsız | Assertion'lar **proven**; `COV_reach_max` **covered**, `COV_reach_12` **unreachable** | Tam ispat. `AST_vacuous` "proven" ama ön koşulu ulaşılamıyor: vacuous. |
| `oc.tcl` | Hatalı tasarım + `ASM_no_inc` | Assertion'lar **proven**; `COV_reach_max` **unreachable** | Yanıltıcı "proven": over-constraint hatayı gizliyor. Cover bunu yakalıyor. |

### Jasper'ın sonuç sözlüğü (mülakatta bu terimlerle konuş)

| Durum | Anlamı | SymbiYosys karşılığı |
|---|---|---|
| **proven** | Tüm derinlikler için ispatlandı | `prove` PASS |
| **cex** | Counterexample bulundu | FAIL + trace |
| **undetermined** (bounded N) | N çevrime kadar hata yok, ötesi bilinmiyor | `bmc` PASS |
| **covered** | Cover'a ulaşan bir iz bulundu | reached cover |
| **unreachable** | Cover'a hiçbir şekilde ulaşılamıyor | unreached cover |

## SymbiYosys ile Jasper karşılaştırması

| | SymbiYosys | JasperGold |
|---|---|---|
| Property yazımı | Immediate (`always_ff` içinde `assert`) | Concurrent SVA (`assert property`) |
| Reset | `f_past_valid` + `assume(rst)` | `reset rst` komutu + `disable iff (rst)` |
| Ortam | `assume` | `assume property` (ayrı dosyada, `bind` ile) |
| Derinlik | `depth` | `set_max_trace_length` |
| Sonuç | `status` dosyası | Property tablosu / `report` |

## Mülakatta işine yarayacak notlar

- **Vacuity:** Jasper birçok assertion için ön koşulun ulaşılabilirliğine kendisi de bakar ve vacuous olanları işaretler. Yine de önemli assertion'ların ön koşuluna açıkça `cover` yazmak iyi bir alışkanlıktır, çünkü raporda net görünür.
- **Over-constraint:** Jasper'da assumption'ları tek tek kapatıp açarak (GUI'de ya da Tcl ile) sonucun nasıl değiştiğine bakılır.
- **Bounded proof:** Büyük tasarımlarda tam ispat çoğu zaman bitmez, sonuç "undetermined, bounded N" olur. "N yeterli mi?" sorusunun cevabı: N, tasarımın ilgili tüm durumlarına ulaşmak için gereken derinlikten (ör. cover'ların ulaşıldığı en derin adımdan) büyük olmalı.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`. Property'leri `counter_props.sv` içine ekle.

1. `dec` için bir assertion yaz: bir azaltma sayacı tam bir eksiltir.
2. `counter.sv` ve `counter_props.sv` içinde `MAX`'ı 15 yap. Hatalı tasarımın 15'ten 0'a sarmasını yakalayan assertion'ı yaz.
3. Reset değerini bozarak (`count <= '0;` yerine `count <= 4'd1;`) düzeltilmiş tasarımı (`fixed.tcl`) koştur. Hangi assertion yakalıyor? Hiçbiri yakalamıyorsa eksik property'yi yaz. Dikkat: `default disable iff (rst)` burada bir tuzak.
4. GUI'de `deep.tcl` counterexample'ını aç. Sayacın 10'dan 11'e çıktığı çevrimi bul.
