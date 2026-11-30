# Ders 3: Bug injection ve mutation testing

**Araç:** SymbiYosys + Python · **Süre:** 2 saat · **Ön koşul:** Ders 1 ve Ders 2

Ders 1 ve 2'de property'ler PASS verince "tasarım doğru" dedik. Ama asıl soru şu: **property'ler yeterli mi?** Hiçbir şeyi kontrol etmeyen bir property seti de PASS verir. Bu derste property setinin kalitesini ölçmeyi öğreneceksin: tasarıma bilerek hatalar koyup (bug injection) property'lerin bunları yakalayıp yakalamadığına bakacaksın. Bunu sistematik ve otomatik yapmanın adı **mutation testing**.

Mülakatlarda bu konu "Doğrulamanın tamamlandığını nasıl bilirsin?", "Property setinin kalitesini nasıl ölçersin?" ya da doğrudan "Bug injection / mutation testing deneyimin var mı?" diye sorulur.

## Çalıştırma

```
source ~/tools/oss-cad-suite/environment
make                  # üç property setiyle mutation analizi (yaklaşık 30 saniye)
make ctrl             # tek bir set: ctrl, data_rtl ya da data
make equiv M=M12      # bir mutantın orijinale eşdeğer olup olmadığını ispatla
make clean
```

## Dosyalar

| Dosya | İçerik |
|---|---|
| `fifo.sv` | Ders 2'deki FIFO, hatasız hali, ve üç property seti |
| `mutate.py` | Mutantları üretir, her birini çalıştırır, sonuç tablosunu basar |
| `Makefile` | Kısayollar |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Kavramlar

| Terim | Anlamı |
|---|---|
| **Mutant** | Tasarımın tek bir küçük değişiklikle bozulmuş kopyası. Örneğin `==` yerine `!=`, `+1` yerine `+2`, bir koşulun silinmesi. |
| **Öldürülmüş (killed) mutant** | Property'lerin yakaladığı mutant: bir assertion bozuldu ya da bir cover'a artık ulaşılamıyor. |
| **Yaşayan (surviving) mutant** | Hiçbir property'nin fark etmediği mutant. Ya property setinde bir boşluk vardır, ya da mutant eşdeğerdir. |
| **Eşdeğer (equivalent) mutant** | Kodu değişmiş ama davranışı aynı kalmış mutant. Hiçbir property onu yakalayamaz, yakalamamalı da. |
| **Mutation skoru** | Öldürülen mutant sayısı / toplam mutant sayısı. Eşdeğer mutantlar hariç tutulunca %100 hedeflenir. |
| **Bug escape** | Doğrulamadan kaçıp sonradan (silikonda, sahada) bulunan hata. Mutation testing bunların sayısını azaltmak için yapılır. |

Bir mutant iki şekilde öldürülür:
1. **Bir assertion bozulur.** Property seti hatayı yakaladı.
2. **Bir cover'a ulaşılamaz hale gelir.** Tasarım artık bir şeyi hiç yapamıyor. Assertion'lar bunu fark etmeyebilir, çünkü "hiçbir şey yapmayan" bir tasarım çoğu assertion'ı boş yere sağlar (vacuity, Ders 1).

## Mutantlar

`mutate.py` içinde 13 mutant tanımlı. Her biri `fifo.sv` içindeki tek bir satır parçasını değiştirir:

| Kimlik | Değişiklik |
|---|---|
| M01 | `full` bir eksik: 3 elemanda dolu |
| M02 | `empty` yanlış: 1 elemanda boş |
| M03 | Doluyken de yazıyor |
| M04 | Boşken de okuyor |
| M05 | Çıkış yanlış işaretçiden okunuyor |
| M06 | Yazılan veri ters çevriliyor |
| M07 | Veri yanlış adrese yazılıyor |
| M08 | Aynı anda okuma varsa `wr_ptr` ilerlemiyor (Ders 2'deki hata) |
| M09 | Sayaç hiç azalmıyor |
| M10 | Doluyken okuma da engelleniyor |
| M11 | Hiç yazmıyor |
| M12 | Sayaç ifadesi yeniden sıralanmış (eşdeğer mutant) |
| M13 | `rd_ptr` reset değeri yanlış |

Gerçek araçlar mutantları otomatik üretir: operatör değiştirme, sabitleri bir artırma/azaltma, koşulları tersine çevirme, sinyalleri sabite bağlama. Burada okunabilir olsun diye elle seçildiler.

## Üç property seti

| Set | İçerik |
|---|---|
| `ctrl` | Ders 2'deki kontrol property'leri (C1–C3) ve cover'lar |
| `data_rtl` | + veri bütünlüğü (izlenen eleman), ama checker tasarımın **iç** `push`/`pop` sinyallerinden besleniyor |
| `data` | + aynı veri bütünlüğü, checker **port'lardan ve spec'ten** besleniyor (`wr_en && !full`, `rd_en && !empty`) |

İkinci ve üçüncü set arasındaki tek fark iki satır:
```systemverilog
// data_rtl: checker tasarımın kendi sinyaline güveniyor (KÖTÜ ÖRNEK)
wire f_push = push;
wire f_pop  = pop;

// data: checker spec'e göre kendi el sıkışmasını hesaplıyor (DOĞRU)
wire f_push = wr_en && !full;
wire f_pop  = rd_en && !empty;
```

## Sonuçlar

Çalıştırmadan önce her setin hangi mutantları kaçıracağını tahmin et.

| Set | Mutation skoru | Yaşayan mutantlar |
|---|---|---|
| `ctrl` | **8/13** | M05, M06, M07, M10, M12 |
| `data_rtl` | **11/13** | M10, M12 |
| `data` | **12/13** | M12 |

**1. Kontrol property'leri veriyi görmez.** `ctrl` seti M05, M06 ve M07'yi kaçırır: bunlar sadece verinin kendisini bozar, işaretçiler ve sayaç doğru çalışmaya devam eder. Veri bütünlüğü kontrolü eklenince üçü de ölür.

**2. Bazı mutantları sadece cover'lar öldürür.** `ctrl` setinde M11 ("hiç yazmıyor") **hiçbir assertion bozulmadan** ölür: `cover (full)` ve `cover (f_push && f_pop)` artık ulaşılamaz. Hiç yazmayan bir FIFO bütün kontrol assertion'larını boş yere sağlar. Cover'ları yazmamış olsaydın bu mutant yaşardı.

**3. Checker'ı RTL'den kopyalama.** `data_rtl` seti M10'u ("doluyken okuma da engelleniyor") kaçırır. Checker, tasarımın kendi `pop` sinyalini kullandığı için tasarımın hatasını aynen devralır: tasarım okumayı reddediyor, checker de "okuma olmadı" diye düşünüyor. `data` setinde checker "spec'e göre FIFO boş değilse okuma kabul edilmeli" diye bağımsız karar verir ve hatayı yakalar.

**4. Eşdeğer mutant normaldir.** M12 hiçbir sette ölmez, çünkü `count + push - pop` ile `count - pop + push` aynı şeydir. Bunun gerçekten eşdeğer olduğunu tahmin etmek yerine ispatlayabilirsin:
```
make equiv M=M12     # EŞDEĞER
make equiv M=M10     # EŞDEĞER DEĞİL, ayrışan iz verilir
```
Bu, orijinal ve mutantı yan yana çalıştıran bir **miter** devresi kurup çıkışlarının hiçbir girişte ayrışmadığını tam ispatla gösterir. Aynı teknik, iki tasarımın eşdeğerliğini kanıtlayan **equivalence checking** (LEC) araçlarının temelidir.

## Endüstride

- **Synopsys Certitude** ve **Cadence JasperGold'un coverage uygulamaları** mutation tabanlı "checker coverage" ölçer: property'lerin tasarımın hangi kısımlarını gerçekten gözlemlediğini raporlar.
- JasperGold'daki **proof core** analizi, bir ispat için tasarımın hangi kısmının gerçekten kullanıldığını gösterir. Bir property'nin hiç ilgilenmediği kodu bulmanın daha hızlı bir yoludur.
- Açık kaynak tarafta Yosys'in `mutate` komutu ve **MCY** (Mutation Cover with Yosys) aracı aynı işi yapar.

## Mülakat için çıkarılacak dersler

1. **"Doğrulamanın tamamlandığını nasıl bilirsin?"** Property'lerin PASS vermesi yetmez. Cover'larla davranışın gerçekten çalıştırıldığını, mutation testing ile property'lerin hataları gerçekten yakaladığını gösteririm. Yaşayan her mutantı inceleyip ya eşdeğer olduğunu ispatlar ya da onu yakalayan bir property eklerim.
2. **Checker'ı spec'ten yaz, RTL'den değil.** Tasarımın iç sinyallerini checker'da kullanmak, tasarımın hatasını checker'a taşır.
3. **Cover'lar sadece vacuity için değil.** "Hiçbir şey yapmayan" mutantları çoğu zaman sadece cover'lar yakalar.
4. **Mutation testing'in sınırları.** Skor sadece denediğin mutant kümesi için geçerlidir. Burada BMC 10 çevrimle sınırlı. Daha derinde ortaya çıkan hatalar için ya derinliği artırırsın ya da tam ispat kullanırsın.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`.

1. `make ctrl` çıktısında yaşayan mutantlara bak. Her biri için, hangi property'nin onu yakalayabileceğini düşün.
2. M11'i `ctrl` setinde öldüren şey ne? Cover'ları silseydin ne olurdu?
3. `data_rtl` seti M10'u neden kaçırıyor? Checker'ın içinde, hatayı "görmezden gelen" satır hangisi?
4. **Kendi mutantını ekle:** `mutate.py` içindeki `MUTANTS` listesine, okuma işaretçisinin iki ilerlediği bir mutant ekle (`rd_ptr <= rd_ptr + 1'b1;` yerine `rd_ptr <= rd_ptr + 2'd2;`). Hangi setlerin onu yakalayacağını tahmin et, sonra çalıştır.
5. `make equiv M=M12` ve `make equiv M=M10` çalıştır. M10'un ayrışan izini (`gtkwave runs/equiv/M10/t/engine_0/trace.vcd`) aç: iki FIFO'nun çıkışları hangi durumda ayrışıyor?
6. **Düşünme sorusu:** `data` setinin skoru 12/13 ve yaşayan tek mutant eşdeğer. Bu, FIFO'nun "tamamen doğrulandığı" anlamına mı gelir?
