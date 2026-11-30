# Ders 2: k-induction, ispatın takılması ve yardımcı invariant'lar

**Araç:** SymbiYosys · **Süre:** 2–3 saat · **Ön koşul:** Ders 1

Ders 1'de BMC'nin sadece ilk N çevrime baktığını gördük. Bu derste **sınırsız ispatın** (k-induction) nasıl çalıştığını, neden çoğu zaman ilk denemede tamamlanamadığını ve bunun **yardımcı invariant'larla** nasıl çözüldüğünü öğreneceksin. Ayrıca formal'da bir FIFO'nun veri bütünlüğünün nasıl doğrulandığını göreceksin. Bu ikisi formal mülakatlarının en sık sorulan konularıdır.

## Çalıştırma

```
source ~/tools/oss-cad-suite/environment
make              # sekiz koşunun hepsi ve sonuç tablosu (yaklaşık 15 saniye)
make ctrl_noh     # tek bir koşu ve özeti
make clean
```

## Dosyalar

| Dosya | İçerik |
|---|---|
| `fifo.sv` | FIFO tasarımı ve property'ler (`ifdef FORMAL` içinde) |
| `fifo.sby` | Sekiz koşu |
| `Makefile` | Koşuları çalıştırıp sonuç tablosunu basar |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Tasarım

4 elemanlık, 8 bitlik senkron bir FIFO. `wr_en` ile yazılır, `rd_en` ile okunur. Doluyken yazma, boşken okuma yok sayılır. Baştaki eleman her zaman `rd_data` çıkışındadır.

İçeride üç bağımsız register var: `count` (eleman sayısı), `wr_ptr` (yazma işaretçisi) ve `rd_ptr` (okuma işaretçisi). Doğru çalışan bir FIFO'da aralarında hep şu ilişki vardır: `wr_ptr - rd_ptr == count` (4 modunda). Ama bu ilişki tasarımın hiçbir yerinde yazılı değildir, kendiliğinden ortaya çıkar. Dersin konusu tam olarak bu.

## Property'ler

**Kontrol property'leri** (her koşuda var):

| Ad | Ne kontrol ediyor |
|---|---|
| C1 | `count` hiçbir zaman 4'ü geçmez. |
| C2 | FIFO boşken `wr_ptr == rd_ptr`. |
| C3 | FIFO doluyken `wr_ptr == rd_ptr` (işaretçiler sarmıştır). |

**Veri bütünlüğü** (`DATA` define'ı ile):

| Ad | Ne kontrol ediyor |
|---|---|
| D1 | Her eleman FIFO'dan yazıldığı sırada ve değiştirilmeden çıkar. |

**Yardımcı invariant'lar** (`HELPER_CTRL`, `HELPER_DATA` define'ları ile):

| Ad | Ne söylüyor |
|---|---|
| H1 | `count == wr_ptr - rd_ptr` (4 modunda) |
| H2 | İzlenen eleman FIFO'nun içindedir (`f_ahead < count`). |
| H3 | İzlenen elemanın değeri, bellekte olması gereken yerde durur. |

## Kavram 1: k-induction nasıl çalışır

Matematikteki tümevarımın aynısı. İki adımı vardır:

1. **Base case:** Resetten başlayan ilk k çevrimde hiçbir assertion bozulmaz. Bu, Ders 1'deki BMC'nin aynısı.
2. **Induction step:** *Herhangi bir* durumdan başlayan k çevrim boyunca assertion'lar doğruysa, k+1'inci çevrimde de doğrudur.

İkisi de geçerse property **her derinlik için** ispatlanmıştır.

Püf nokta, ikinci adımdaki "herhangi bir durum" kısmında. Solver bu adımda resetten başlamak zorunda değildir. Assertion'ları sağlayan **her** durumdan başlayabilir, gerçekte hiç ulaşılamayan durumlar dahil.

## Kavram 2: induction neden takılır

`ctrl_noh` koşusu UNKNOWN döner: base case geçti, induction step geçemedi. Yani property ne ispatlandı ne de çürütüldü. Solver'ın verdiği counterexample (`fifo_ctrl_noh/engine_0/trace_induct.vcd`) şöyle bir durumdan başlıyor:

| | count | wr_ptr | rd_ptr |
|---|---|---|---|
| Başlangıç | 1 | 0 | 1 |

FIFO'da 1 eleman var ama wr_ptr, rd_ptr'nin **gerisinde**. Gerçekte bu imkânsız: 1 elemanlı bir FIFO'da wr_ptr, rd_ptr'nin bir ilerisinde olmalı. Ama bu durum C1, C2, C3'ün hiçbirini bozmuyor: FIFO ne boş ne dolu. Solver bu durumda istediği kadar bekliyor, sonra bir okuma yapıyor. FIFO boşalıyor ama işaretçiler eşit değil, yani C2 bozuluyor.

**Bu bir tasarım hatası değil, property setindeki bir eksiklik.** Tasarım bu duruma hiçbir zaman gelmez, ama property'ler bunu söylemiyor.

## Kavram 3: yardımcı invariant

Çözüm, tasarımın gerçekte hep doğru olan ilişkisini bir assertion olarak yazmak:

```systemverilog
// H1: işaretçilerin farkı eleman sayısına eşittir (2**AW modunda).
assert (count[AW-1:0] == wr_ptr - rd_ptr);
```

Artık solver induction'da H1'i sağlamayan durumlardan başlayamaz. Ulaşılamayan durumlar elenir ve `ctrl` koşusu PASS olur.

Yardımcı invariant'ın kendisi de bir assertion'dır ve o da ispatlanır. Yani "hile" yapmıyorsun: yanlış bir yardımcı yazarsan, kendisi FAIL verir.

Veri bütünlüğünde de aynı şey olur: `data_noh` (sadece H1 ile) takılır, çünkü solver belleğin içeriği hakkında da gerçekte imkânsız durumlardan başlayabilir. H2 ve H3 izlenen elemanın FIFO'da ve doğru adreste olduğunu söyler, ve `data` PASS olur.

## Kavram 4: veri bütünlüğü ve "izlenen eleman" yöntemi

Bir FIFO'nun her elemanını tek tek takip etmek pahalıdır. Formal'da bunun yerine şu yapılır:
- Solver, push edilen elemanlardan **herhangi birini** izlemeyi seçebilir (`f_pick` serbest bir giriştir).
- Seçilen elemanın değeri (`f_val`) ve önünde kaç eleman olduğu (`f_ahead`) tutulur.
- Eleman başa geldiğinde (`f_ahead == 0`) çıkışta `f_val` görünmek zorundadır.

Solver **her** elemanı seçebildiği için, bu tek kontrol bütün elemanlar için hem sıranın hem de verinin doğru olduğunu kanıtlar. Mülakatta "formal'da FIFO'yu nasıl doğrularsın?" sorusunun cevabı budur. Literatürde "tracked/symbolic element", "wolper coloring" gibi adlarla geçer.

## Kavram 5: motorlar (engine) farklıdır

`pdr` koşusu, hiçbir yardımcı invariant olmadan PASS verir. Sebebi farklı bir ispat motoru kullanması: **IC3/PDR**. k-induction'dan farklı olarak PDR, ispat için gereken invariant'ları kendisi arar ve çoğu zaman bulur.

| Motor | Güçlü yanı | Zayıf yanı |
|---|---|---|
| BMC | Hata bulmada hızlı, counterexample kısa | Sadece N çevrim; derinlik arttıkça süre hızla büyür |
| k-induction | Basit, hızlı | Ulaşılamayan durumlar yüzünden takılır; yardımcı ister |
| IC3/PDR | İnvariant'ları kendisi bulur | Büyük tasarımlarda yavaşlayabilir |

JasperGold gibi ticari araçlar çok sayıda motoru paralel çalıştırır ve hangisi önce biterse onu kullanır. Yine de büyük tasarımlarda motorların bulamadığı invariant'lar olur. Yardımcı invariant yazmak bu yüzden formal mühendisinin temel becerilerinden biridir.

## Sekiz koşu

Çalıştırmadan önce tahmin et.

| Koşu | Ne | Sonuç | Ders |
|---|---|---|---|
| `ctrl_noh` | Kontrol property'leri, k-induction, yardımcı yok | **UNKNOWN** | Induction ulaşılamayan bir durumdan başlayıp C2'yi bozdu. |
| `ctrl` | + H1 | **PASS** | Yardımcı invariant ulaşılamayan durumları eledi. |
| `data_noh` | + veri bütünlüğü (D1), sadece H1 | **UNKNOWN** | Bu sefer D1 takıldı: bellek içeriği için de yardımcı gerekiyor. |
| `data` | + H2 ve H3 | **PASS** | Veri bütünlüğü sınırsız olarak ispatlandı. |
| `pdr` | Veri bütünlüğü, IC3/PDR motoru, yardımcı yok | **PASS** | PDR invariant'ları kendisi buldu. |
| `bmc` | Veri bütünlüğü, BMC derinliği 12 | **PASS** | Sadece 12 çevrim için garanti. |
| `reach` | Cover'lar | **PASS** | FIFO doluyor, aynı anda yazma ve okuma oluyor, izlenen eleman okunuyor. |
| `bug` | Hatalı tasarım | **FAIL** (5. adım) | Aynı anda yazma ve okuma gelince `wr_ptr` ilerlemiyor; D1 veri bozulmasını yakaladı. |

SymbiYosys'te **UNKNOWN**, "base case geçti ama induction tamamlanamadı" demektir. JasperGold'daki karşılığı **undetermined**'dır.

## Mülakat için çıkarılacak dersler

1. **"Proof undetermined/UNKNOWN çıktı, ne yaparsın?"** Önce induction counterexample'ına bakarım. Başlangıç durumu gerçekte ulaşılabilir mi? Ulaşılabilirse gerçek bir hata vardır. Ulaşılamıyorsa, o durumu eleyen bir yardımcı invariant yazarım.
2. **Derinliği artırmak her zaman çözmez.** Ulaşılamayan durum "sabit" kalabiliyorsa (burada FIFO boş beklerken), solver onu istediği kadar uzatır. Alıştırma 2'de bunu göreceksin.
3. **Yardımcı invariant hile değildir.** O da ispatlanması gereken bir assertion'dır. Yanlış yazarsan kendisi FAIL verir.
4. **BMC'nin maliyeti derinlikle hızla artar.** Bu FIFO'da derinlik 10 yaklaşık 2 saniye, 15 yaklaşık 50 saniye, 20 ise yaklaşık 20 dakika sürdü. Yardımcılarla tam ispat 2 saniye. İyi yazılmış yardımcılar hem daha güçlü hem daha ucuz bir sonuç verir.
5. **Veri bütünlüğü için izlenen eleman yöntemi.** Tek bir serbest eleman bütün elemanları temsil eder.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`.

1. `ctrl_noh` koşusunun induction counterexample'ını aç (`gtkwave fifo_ctrl_noh/engine_0/trace_induct.vcd`). `count`, `wr_ptr` ve `rd_ptr` değerlerine bak. Başlangıç durumu neden gerçekte ulaşılamaz? C2 hangi çevrimde ve neden bozuluyor?
2. `fifo.sby` içinde `ctrl_noh: depth 10` satırını `depth 30` yap. Induction tamamlanıyor mu? Neden?
3. `fifo.sv` içindeki H1'e bakmadan, `ctrl_noh` koşusunu PASS yapacak yardımcı invariant'ı kendin yaz. İpucu: 1. alıştırmadaki durumda hangi ilişki bozuk?
4. Hatalı tasarımı veri bütünlüğü kontrolü olmadan (`-DBUG`, `-DDATA` yok) BMC ile koştur. Kontrol property'leri hatayı yakalıyor mu? Veri kontrolünün avantajı ne?
5. **BMC maliyeti (isteğe bağlı, uzun sürer):** `bmc` koşusunun derinliğini 15 ve sonra 20 yap. Süreleri `data` koşusuyla karşılaştır. Uyarı: derinlik 20 yaklaşık 20 dakika sürebilir.
6. **Düşünme sorusu:** `f_pick` neden serbest bir giriş? Solver'ın izlenecek elemanı kendisinin seçmesi neden bütün elemanları kapsar?
