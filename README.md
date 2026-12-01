# Formal Doğrulama Kursu

SystemVerilog assertion'ları (SVA) ve formal verification üzerine, kendi kendine çalışılabilen kısa bir kurs. Hedef, formal ağırlıklı bir teknik mülakata (yaklaşık 60 dakika) hazır olmak: proof depth, vacuity, over-constraint, k-induction ve bug injection konularını hem anlatabilmek hem de bir araçta gösterebilmek.

Her ders küçük bir tasarım, hazır koşular, açıklamalar, alıştırmalar ve çözümlerden oluşur. Kursu takip etmek için bu klasörün dışında bir şeye ihtiyacın yok. Ders 3'teki script'ler için Python 3 gerekir.

## Kimin için

- SystemVerilog ile RTL yazabilen ya da okuyabilen, simülasyon tabanlı doğrulamayı (UVM, testbench) bilen biri.
- Formal verification'a yeni başlayan biri. Önceden formal bilgisi gerekmez.
- Temel Linux terminal kullanımı yeterli.

## İki kol

Dersler iki kolda, aynı tasarımlar ve aynı kavramlarla hazırlandı:

| Klasör | Araç | Ne zaman |
|---|---|---|
| `oss/` | **SymbiYosys** (açık kaynak) | Her bilgisayarda çalışır, ücretsizdir. **Buradan başla.** Tüm sonuçlar doğrulanmıştır. |
| `jasper/` | **JasperGold** (Cadence, lisanslı) | Jasper lisansı olan bir sunucuya erişimin varsa. Sektörde en yaygın formal araç budur. |

İki kolda da aynı dersi yapmak en iyisi: önce `oss/` ile kavramı öğren, sonra `jasper/` ile aynısını endüstri aracında ve endüstrinin kullandığı SVA yazımıyla tekrarla.

## Kurulum

### Açık kaynak kol (`oss/`)

Gereken her şey (SymbiYosys, Yosys, SMT solver'lar, Verilator, Icarus Verilog, GTKWave) YosysHQ'nun hazır paketi **OSS CAD Suite** içinde gelir. Yönetici (sudo) yetkisi gerekmez.

Linux (x86-64) için:
```
bash tools/install_oss_cad_suite.sh            # ~/tools/oss-cad-suite altına kurar
bash tools/install_oss_cad_suite.sh /opt/eda   # ya da istediğin bir klasöre
```
Paket yaklaşık 750 MB indirir. Başka bir işletim sistemi kullanıyorsan uygun paketi buradan indir: https://github.com/YosysHQ/oss-cad-suite-build/releases

Kurulumdan sonra **her yeni terminalde** araçları yükle:
```
source ~/tools/oss-cad-suite/environment
sby --help        # çalışıyorsa kurulum tamam
```

### JasperGold kolu (`jasper/`)

JasperGold lisanslı bir araçtır ve bu kurs onu kurmaz. Jasper'ın kurulu olduğu sunucuda aracı nasıl başlattığın oraya göre değişir (örneğin `module load jasper`). Sunucunun kendi kurulum notuna bak. Araç başlayınca komut `jg` olur.

> Jasper kolundaki Tcl script'leri Jasper'da henüz çalıştırılmadı; SystemVerilog dosyalarının sözdizimi Verilator ile kontrol edildi. Bir komut sunucundaki Jasper sürümünde hata verirse, hata mesajına göre küçük düzeltmeler gerekebilir.

## Dersler

| Ders | Konu | Durum |
|---|---|---|
| `01_counter` | assert / assume / cover, BMC derinliği, counterexample, vacuity, over-constraint | hazır |
| `02_fifo` | k-induction, ispatın takılması, yardımcı invariant'lar, IC3/PDR, FIFO veri bütünlüğü | hazır |
| `03_mutation` | Bug injection ve mutation testing, cover'ların rolü, checker'ı spec'ten yazmak, eşdeğer mutantlar ve miter | hazır |
| `mulakat` | Mülakat soru bankası: 32 soru ve örnek cevap, 14 SVA yazma sorusu, 60 dakikalık prova planı | hazır |

## Bir ders nasıl çalışılır

1. Dersin klasöründeki `README.md`'yi oku.
2. Koşuları çalıştırmadan önce sonuçlarını **tahmin et**. Formal'ı öğrenmenin en hızlı yolu tahmininin neden yanlış çıktığını anlamaktır.
3. Koşuları çalıştır:
   - `oss/` derslerinde: `make` (bütün koşular ve bir sonuç tablosu)
   - `jasper/` derslerinde: `jg -batch <koşu>.tcl`
4. Sonuçları README'deki beklenen sonuçlarla karşılaştır.
5. Alıştırmaları yap. Takılırsan ya da bitirince `SOLUTIONS.md`'ye bak.

## Sonuçları okumak (SymbiYosys)

Her koşu `<dosya>_<koşu>/` adlı bir klasör oluşturur:

| Dosya | İçerik |
|---|---|
| `status` | `PASS` ya da `FAIL` (sonrasındaki sayılar araç içi kodlardır) |
| `logfile.txt` | Ayrıntılı log. En alttaki `summary:` satırları hangi assertion'ın hangi adımda bozulduğunu ya da hangi cover'a ulaşılamadığını söyler. |
| `engine_0/trace.vcd` | Counterexample dalga formu. `gtkwave engine_0/trace.vcd` ile açılır. |

Dikkat: cover modunda (`mode cover`) **FAIL**, "en az bir cover'a ulaşılamadı" demektir. Hangisinin ulaşılamadığı logun sonunda yazar.

## Terimler sözlüğü

| Terim | Anlamı |
|---|---|
| **assert** | Her zaman doğru olması gereken özellik. Araç bunu bozan bir giriş dizisi arar. |
| **assume** | Girişler hakkında bir kural. Araç bu kuralın dışındaki girişleri denemez. Testbench'teki constraint'e benzer. |
| **cover** | Ulaşılması beklenen bir durum. Araç oraya giden bir iz bulmaya çalışır. Functional coverage'a benzer. |
| **Counterexample (CEX)** | Bir assertion'ı bozan somut giriş dizisi. Dalga formu olarak incelenir. |
| **BMC** (Bounded Model Checking) | Tasarımı ilk N çevrim için inceleme. "N çevrime kadar hata yok" der, ötesini bilmez. |
| **Proof depth / bound** | BMC'nin incelediği çevrim sayısı (N). |
| **k-induction / full proof** | Her derinlik için geçerli, sınırsız ispat. |
| **Vacuity** | Bir assertion'ın ön koşulu hiç gerçekleşmediği için hiçbir şey kontrol etmeden "geçmesi". |
| **Over-constraint** | Fazla ya da yanlış bir `assume` yüzünden gerçek girişlerin de yasaklanması. Sonuç boş yere PASS olur. |
| **Antecedent / consequent** | `a \|-> b` ifadesinde `a` ön koşul (antecedent), `b` sonuçtur (consequent). |
| **bind** | Property modülünü RTL'e dokunmadan tasarıma bağlayan SystemVerilog yapısı. |

## Klasör yapısı

```
README.md                 bu dosya
tools/                    kurulum script'i
oss/<ders>/               SymbiYosys kolu: tasarım, .sby, Makefile, README.md, SOLUTIONS.md
jasper/<ders>/            JasperGold kolu: tasarım, property'ler, .tcl, README.md, SOLUTIONS.md
mulakat/                  Ders 4: araçtan bağımsız soru bankası ve SVA örnekleri
```
