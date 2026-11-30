# Ders 3 (JasperGold): mutation testing

**Araç:** JasperGold + Python · **Süre:** 1–2 saat · **Ön koşul:** `../../oss/03_mutation` dersi (kavramlar orada ayrıntılı anlatılıyor), Jasper lisansı olan bir sunucu

Tasarım, mutantlar ve property setleri `oss/03_mutation` ile aynı. Mutant listesi de ortak: `mutate_jg.py` onu doğrudan `../../oss/03_mutation/mutate.py` dosyasından okur. Burada property'ler concurrent SVA ile yazılmış ve her mutant Jasper ile tam ispatla deneniyor.

> Bu dosyalar Jasper'da henüz çalıştırılmadı. SystemVerilog sözdizimi (13 mutantın hepsi dahil) Verilator ile, script'in sonuç okuma kısmı sahte bir Jasper komutuyla test edildi. Sonuçları dosyaya yazan Tcl komutları (`get_property_list`, `get_status`) sunucundaki Jasper sürümünde farklıysa, ilk koşunun `runs/<set>/orijinal/jg.log` dosyasına bakıp `mutate_jg.py` içindeki `TCL` şablonunu düzelt.

## Çalıştırma

```
cd jasper/03_mutation
make                  # üç property setiyle mutation analizi
make ctrl             # tek bir set: ctrl, data_rtl ya da data
make JG="jg" JOBS=2   # Jasper komutu ve paralel koşu sayısı
make clean
```

Her mutant ayrı bir Jasper koşusudur. 13 mutant × 3 set ve her setin hatasız tasarım koşusuyla toplam 42 koşu yapılır. `JOBS`'u aynı anda kullanabileceğin Jasper lisansı sayısından fazla yapma.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `fifo.sv` | Hatasız FIFO (sadece RTL) |
| `fifo_ctrl_props.sv` | Kontrol property'leri C1–C3 ve cover'lar |
| `fifo_data_props.sv` | Veri bütünlüğü; `RTL_HANDSHAKE` parametresiyle checker'ı port'lardan ya da iç sinyallerden besler |
| `bind_data.sv`, `bind_data_rtl.sv` | Veri checker'ını iki farklı şekilde bağlar |
| `mutate_jg.py` | Her mutant için bir klasör, bir Tcl script'i ve bir Jasper koşusu oluşturur; sonuçları toplar |
| `Makefile` | Kısayollar |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Nasıl çalışıyor

Her mutant için `runs/<set>/<mutant>/` klasöründe:
1. Bozulmuş `fifo.sv` ve property dosyaları kopyalanır.
2. `run.tcl` oluşturulur: analyze, elaborate, clock, reset, `stopat`, `prove -all`, sonra her property'nin durumu `results.txt`'ye yazılır.
3. `jg -batch run.tcl` çalışır, çıktısı `jg.log`'a gider.
4. `results.txt`'de bir assertion **cex** ya da bir cover **unreachable** ise mutant öldü sayılır.

## Beklenen sonuçlar

Açık kaynak kolda doğrulanan sonuçlarla aynı olmalı:

| Set | Mutation skoru | Yaşayan mutantlar |
|---|---|---|
| `ctrl` | 8/13 | M05, M06, M07, M10, M12 |
| `data_rtl` | 11/13 | M10, M12 |
| `data` | 12/13 | M12 (eşdeğer) |

Tek fark olabilecek yer: açık kaynak kolda BMC 10 çevrimle sınırlıydı, burada Jasper tam ispat yapıyor. Bu küçük FIFO'da bütün hatalar 10 çevrimden önce ortaya çıktığı için sonuç değişmemeli.

## Jasper'ın kendi araçları

Bu dersteki script mutation testing'in mantığını göstermek için elle yazıldı. Endüstride bu işi araçlar yapar:
- **JasperGold'un coverage uygulaması:** Property'lerin tasarımın hangi kısımlarını gözlemlediğini (checker coverage) ve hangi kısımlarına hiç ulaşılamadığını (unreachable code) raporlar.
- **Proof core:** Bir ispat için tasarımın hangi kısmının gerçekten kullanıldığını gösterir. Hiçbir ispatın proof core'unda olmayan bir satır, hiçbir property'nin kontrol etmediği bir satırdır. Mutation testing'den çok daha hızlı bir ilk bakış verir.
- **Synopsys Certitude:** Mutation tabanlı doğrulama kalitesi ölçümü için ayrı bir araç.

Bu uygulamalar ayrı lisans gerektirebilir. Sunucunda varsa, aynı FIFO üzerinde proof core raporunu almak iyi bir ek alıştırma olur.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`.

1. `make ctrl` çalıştır. Yaşayan mutantları açık kaynak koldaki sonuçlarla karşılaştır. Fark var mı?
2. `runs/data_rtl/M10/` klasöründe Jasper'ı GUI ile aç (`jg run.tcl`). Bütün assertion'lar proven çıkıyor. `bind_data_rtl.sv`'yi `bind_data.sv` ile değiştirip tekrar çalıştır. Hangi property cex veriyor? Counterexample'da FIFO doluyken okuma gelen çevrimi bul.
3. `mutate.py` içindeki `MUTANTS` listesine (açık kaynak kolda) kendi mutantını ekle. `make` her iki kolda da onu otomatik dener. Jasper'da hangi property onu öldürüyor?
