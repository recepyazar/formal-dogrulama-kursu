# Ders 4: Mülakat soru bankası

**Süre:** 2–3 saat (tekrar için kısaltılabilir) · **Ön koşul:** Ders 1–3

Formal ağırlıklı bir teknik mülakatta (yaklaşık 60 dakika) en sık sorulan sorular ve örnek cevapları. Sorular araçtan bağımsızdır; gerektiğinde SymbiYosys ve JasperGold karşılıkları verilmiştir.

## Nasıl çalışılır

1. Her soruyu oku ve cevabı **sesli** ya da yazılı olarak kendin ver. Mülakatta konuşacaksın; kafanda bilmek yetmez.
2. Sonra "Örnek cevap" kutusunu aç ve karşılaştır. Örnek cevaplar kısa tutuldu: mülakatta 1–2 dakikada söyleyebileceğin uzunlukta.
3. Cevabın ilgili dersteki bir koşuya dayanıyorsa (örneğin "Ders 2, `ctrl_noh`"), o koşuyu tekrar çalıştır. Somut bir örnek anlatabilmek, tanım ezberlemekten çok daha etkilidir.
4. "SVA yazma soruları" bölümünde önce property'yi kendin yaz, sonra `sva_ornekleri.sv` ile karşılaştır.

## Dosyalar

| Dosya | İçerik |
|---|---|
| `README.md` | Soru bankası ve örnek cevaplar |
| `sva_ornekleri.sv` | SVA yazma sorularının cevapları (Verilator ile sözdizimi kontrol edildi) |

---

## A. Temeller

**A1. Formal verification ile simülasyon arasındaki fark nedir? Hangisini ne zaman kullanırsın?**

<details><summary>Örnek cevap</summary>

Simülasyon, benim verdiğim girişlerle tasarımı çalıştırır; düşünmediğim bir senaryoyu test etmemiş olurum. Formal'da girişleri ben vermem: araç, kısıtlara uyan bütün giriş dizilerini matematiksel olarak inceler ve bir property'yi bozan bir dizi arar. Bulursa counterexample verir, bulamazsa property'yi ispatlar.

Formal'ı kontrol ağırlıklı, durum uzayı makul bloklarda kullanırım: hakemler (arbiter), FIFO'lar, el sıkışma protokolleri, durum makineleri, kilitlenme (deadlock) kontrolü. Büyük veri yolları, uzun algoritmik işlem zincirleri (örneğin bir DSP filtresi) ve tam sistem seviyesi için simülasyon daha uygundur. İkisi birbirini tamamlar: formal köşe durumlarını kapsar, simülasyon sistem seviyesini.
</details>

**A2. `assert`, `assume` ve `cover` arasındaki fark nedir?**

<details><summary>Örnek cevap</summary>

- `assert`: Her zaman doğru olması gereken özellik. Araç bunu bozan bir giriş dizisi arar.
- `assume`: Girişler hakkında bir kural. Araç bu kuralın dışındaki girişleri denemez. Simülasyondaki constraint'e benzer.
- `cover`: Ulaşılması beklenen bir durum. Araç oraya giden bir iz bulmaya çalışır.

Assume'lar dikkat gerektirir: yanlış bir assume gerçek davranışları da yasaklar ve sonuçları anlamsız kılar. Cover'lar hem davranışın gerçekten çalıştırıldığını gösterir hem de over-constraint ve vacuity'yi yakalar. (Ders 1)
</details>

**A3. BMC nedir? "Bounded proof" bir ispat mıdır?**

<details><summary>Örnek cevap</summary>

BMC (Bounded Model Checking), tasarımı resetten başlayarak ilk N çevrim için inceler. Sonucu "N çevrime kadar hiçbir giriş dizisi property'yi bozamaz" demektir. N'den sonrası hakkında bir şey söylemez, yani tam bir ispat değildir. Jasper'da "undetermined, bounded N" olarak görünür.

Ders 1'de 5 çevrimlik BMC hatalı bir sayaçta PASS verdi, çünkü hata 13. çevrimde ortaya çıkıyordu.
</details>

**A4. Bounded bir sonucun yeterli olup olmadığına nasıl karar verirsin?**

<details><summary>Örnek cevap</summary>

N, tasarımın ilgili bütün durumlarına ulaşmak için gereken derinlikten büyük olmalı. Bunu cover'larla ölçerim: önemli durumlar (FIFO dolu, sayaç maksimumda, en kötü gecikme) için cover yazar, en derin cover'ın kaçıncı çevrimde ulaşıldığına bakarım. N bundan küçükse sonuç güvenilmez. Ayrıca tasarımın "sequential depth"ine, yani resetten en uzak durumun kaç çevrim uzakta olduğuna bakılır. Bu yetmiyorsa tam ispata (k-induction, PDR) giderim.
</details>

**A5. Counterexample (CEX) aldın. İlk ne yaparsın?**

<details><summary>Örnek cevap</summary>

Önce counterexample'ın gerçek olup olmadığına bakarım. Üç olasılık var:
1. **Gerçek bir tasarım hatası:** İz, spec'e uyan girişlerle tasarımın yanlış davrandığını gösteriyor. Tasarımcıya bildiririm.
2. **Eksik bir assume:** İz, gerçekte hiç gelmeyecek bir giriş kullanıyor (örneğin protokolü ihlal eden bir istek). Spec'e dayanarak eksik kısıtı eklerim; ama keyfi bir assume eklemem.
3. **Yanlış bir property:** Property, spec'i yanlış ifade ediyor. Property'yi düzeltirim.

İzi en kısa haliyle incelerim; araçlar zaten en kısa counterexample'ı verir.
</details>

## B. SVA

**B1. `|->` ile `|=>` arasındaki fark nedir?**

<details><summary>Örnek cevap</summary>

İkisi de implication (ima) operatörüdür. `a |-> b`: `a` doğruysa **aynı çevrimde** `b` de doğru olmalı (overlapping). `a |=> b`: `a` doğruysa **bir sonraki çevrimde** `b` doğru olmalı (non-overlapping). `a |=> b`, `a |-> ##1 b` ile aynıdır.
</details>

**B2. Immediate ve concurrent assertion farkı nedir?**

<details><summary>Örnek cevap</summary>

Immediate assertion (`assert (x == y);`) bir prosedürel blok içinde, o satır çalıştığı anda değerlendirilir; zaman kavramı yoktur. Concurrent assertion (`assert property (...)`) bir saate bağlıdır, sinyalleri saat kenarında örnekler ve birden fazla çevrime yayılan diziler (`##`, `[*]`) içerebilir. Formal araçlarda ve endüstride property'ler genelde concurrent yazılır. (Ders 1: SymbiYosys kolunda immediate, Jasper kolunda concurrent yazım)
</details>

**B3. `disable iff` ne işe yarar? Bir tuzağı var mı?**

<details><summary>Örnek cevap</summary>

Koşul doğru olduğu sürece (genelde reset) property'nin değerlendirmesini iptal eder. Reset sırasında anlamsız hatalar almamak için kullanılır.

Tuzak: Reset davranışının kendisini kontrol eden bir property'yi (`rst |=> count == 0`) `default disable iff (rst)` altında yazarsan, ön koşul tam da reset olduğu için property hiç kontrol edilmez, vacuous olur. Bu property için `disable iff (1'b0)` ile disable koşulu kaldırılmalı. (Ders 1, Jasper çözümleri)
</details>

**B4. `$past`, `$rose`, `$fell`, `$stable` ne yapar?**

<details><summary>Örnek cevap</summary>

- `$past(x)`: x'in bir önceki çevrimdeki değeri. `$past(x, n)` n çevrim öncesi.
- `$rose(x)`: x bu çevrimde 1, önceki çevrimde 0 (yükselen kenar).
- `$fell(x)`: düşen kenar.
- `$stable(x)`: x önceki çevrimle aynı.

Dikkat: İlk çevrimde `$past` tanımsızdır; property'leri resetten sonrasına kısıtlamak gerekir.
</details>

**B5. Safety ve liveness property farkı nedir? Formal'da nasıl ele alınırlar?**

<details><summary>Örnek cevap</summary>

Safety: "Kötü bir şey hiçbir zaman olmaz" (FIFO taşmaz, iki onay aynı anda verilmez). Bozulduğunda sonlu bir counterexample vardır.

Liveness: "İyi bir şey eninde sonunda olur" (her istek eninde sonunda onaylanır). `s_eventually` gibi güçlü (strong) operatörlerle yazılır. Bozulduğunda counterexample sonsuz bir döngüdür (istek sonsuza kadar bekler). BMC liveness'ı ispatlayamaz, sadece döngü bularak çürütebilir. Sınırsız ispat gerekir.

Pratikte liveness çoğu zaman sınırlı bir safety property'ye çevrilir: "her istek en fazla 8 çevrimde onaylanır". Bu hem daha kolay ispatlanır hem de spec'te genelde zaten bir gecikme sınırı vardır.
</details>

**B6. Bir property'nin vacuous olması ne demek? Nasıl tespit edersin?**

<details><summary>Örnek cevap</summary>

Implication'ın ön koşulu (antecedent) hiçbir zaman gerçekleşmiyorsa, property hiçbir şey kontrol etmeden "geçer". Bu tehlikelidir, çünkü yeşil bir sonuç görürsün ama hiçbir şey doğrulanmamıştır.

Tespit: Her önemli assertion'ın ön koşuluna bir cover yazarım. Cover ulaşılamazsa assertion vacuous'tur. Jasper gibi araçlar bunu otomatik de raporlar. Ders 1'de `count == 12 |-> ...` assertion'ı tam bu yüzden "geçiyordu"; MAX değiştirilip 12 ulaşılabilir hale gelince ilk kez kontrol edildi ve aslında baştan beri yanlış olduğu ortaya çıktı.
</details>

## C. Ortam ve kısıtlar

**C1. Over-constraint nedir? Nasıl fark edersin?**

<details><summary>Örnek cevap</summary>

Fazla ya da yanlış bir assume'un gerçek giriş davranışlarını da yasaklaması. Sonuçlar PASS görünür ama boş yere; hatayı tetikleyen giriş yasaklandığı için hata görünmez.

Fark etmek için: önemli durumlar için cover yazarım. Bir cover ulaşılamaz hale geldiyse bir assume fazla kısıtlıyordur. Ayrıca assume'ları tek tek kaldırıp sonucun nasıl değiştiğine bakarım. Ders 1'de `assume(!inc)` hatayı gizledi; `cover (count == MAX)` ulaşılamaz olunca ortaya çıktı.
</details>

**C2. Bir bloğu formal'da doğrularken giriş kısıtlarını (assume) nereden alırsın?**

<details><summary>Örnek cevap</summary>

Spec'ten ve bloğun bağlandığı diğer blokların garantilerinden. Örneğin bir AXI slave'i doğrularken master tarafının AXI kurallarına uyduğunu (valid yükseldiyse ready gelene kadar düşmez, veri sabit kalır) assume ederim. Bu assume'lar komşu bloğun assertion'larıdır: komşu blokta aynı kurallar assert edilip ispatlanmalı. Buna assume-guarantee yaklaşımı denir. Keyfi, "counterexample'ı yok etsin diye" eklenen assume'lardan kaçınırım.
</details>

**C3. Assume-guarantee yaklaşımı nedir?**

<details><summary>Örnek cevap</summary>

Büyük bir tasarımı parçalara bölüp her parçayı ayrı doğrulamak. A bloğunun çıkışları hakkındaki property'ler A'da assert edilip ispatlanır; aynı property'ler B bloğunu doğrularken B'nin girişleri için assume olarak kullanılır. Her assume başka bir yerde ispatlanmış bir assertion olduğu için zincirde boşluk kalmaz. Formal'ı büyük tasarımlara ölçeklemenin ana yoludur.
</details>

## D. İspatı tamamlamak

**D1. k-induction nasıl çalışır?**

<details><summary>Örnek cevap</summary>

İki adımı var. Base case: resetten başlayan ilk k çevrimde property bozulmaz (BMC). Induction step: herhangi bir durumdan başlayan k çevrim boyunca property doğruysa, k+1'incide de doğrudur. İkisi de geçerse property her derinlik için ispatlanmıştır.

Püf nokta induction step'te: solver resetten başlamak zorunda değildir, property'leri sağlayan her durumdan başlayabilir, gerçekte ulaşılamayan durumlar dahil.
</details>

**D2. Proof "undetermined" ya da "unknown" çıktı. Ne yaparsın?**

<details><summary>Örnek cevap</summary>

Önce induction counterexample'ına bakarım: solver hangi durumdan başlamış? Bu durum gerçekte ulaşılabilir mi?
- Ulaşılabilirse: gerçek bir hata vardır, sadece daha derindedir. BMC derinliğini artırıp bulurum.
- Ulaşılamıyorsa: o durumu eleyen bir yardımcı invariant (helper) yazarım.

Ders 2'deki FIFO'da solver `count = 1`, `wr_ptr = 0`, `rd_ptr = 1` durumundan başladı: gerçekte imkânsız, çünkü 1 elemanlı bir FIFO'da wr_ptr rd_ptr'nin bir ilerisindedir. `count == wr_ptr - rd_ptr` yardımcısını ekleyince ispat tamamlandı.

Bunun dışında başka motorlar denerim (PDR invariant'ları kendisi bulabilir) ve tasarımı küçültürüm (abstraction, aşağıda).
</details>

**D3. Yardımcı invariant hile midir?**

<details><summary>Örnek cevap</summary>

Hayır. Yardımcı invariant bir assume değil, bir assertion'dır ve o da ispatlanır. Yanlış bir yardımcı yazarsam kendisi FAIL verir, diğer property'leri sahte biçimde kurtaramaz. Ders 2'de bilerek yanlış yazılan bir yardımcı base case'de hemen bozuldu.

Aynı ilişkiyi assume olarak yazmak ise tehlikeli olurdu: o zaman over-constraint olur.
</details>

**D4. Derinliği artırmak induction'ı her zaman kurtarır mı?**

<details><summary>Örnek cevap</summary>

Hayır. Ulaşılamayan durum kendi kendini koruyabiliyorsa (giriş gelmeyince değişmiyorsa), solver o durumda istediği kadar bekleyip sonra hatayı tetikler. Derinlik ne olursa olsun aynı iz bulunur. Ders 2'de induction derinliği 10'dan 30'a çıkarıldı ve hâlâ takıldı. Bu durumda tek çözüm yardımcı invariant'tır.
</details>

**D5. k-induction, BMC ve IC3/PDR motorlarını karşılaştır.**

<details><summary>Örnek cevap</summary>

- **BMC:** Hata bulmada hızlıdır, counterexample'ı kısadır. Ama sadece N çevrim için sonuç verir ve maliyeti derinlikle hızla artar. Ders 2'deki FIFO'da derinlik 10 yaklaşık 2 saniye, 20 ise 20 dakikadan uzun sürdü.
- **k-induction:** Basit ve hızlıdır, ama ulaşılamayan durumlar yüzünden takılır ve yardımcı ister.
- **IC3/PDR:** İspat için gereken invariant'ları kendisi arar, çoğu zaman bulur. Ders 2'deki FIFO'yu yardımcısız ispatladı. Büyük tasarımlarda yavaşlayabilir.

Ticari araçlar birçok motoru paralel çalıştırır ve önce biteni kullanır.
</details>

**D6. Bir ispat çok uzun sürüyor ya da bitmiyor. Tasarımı nasıl küçültürsün?**

<details><summary>Örnek cevap</summary>

Abstraction teknikleri:
- **Parametreleri küçültmek:** FIFO derinliğini 64 yerine 4, veri genişliğini 32 yerine 2 bit yapmak. Kontrol mantığı genelde parametreden bağımsızdır.
- **Black-box:** Property'yle ilgisi olmayan bir alt bloğu (örneğin bir çarpıcı) kara kutu yapmak; çıkışları serbest girişe döner.
- **Cut point (stopat):** Bir iç sinyali kesip serbest bırakmak. Arkasındaki mantık analizden çıkar. Kesilen sinyal artık her değeri alabildiği için sonuç güvenli taraftadır (over-approximation): PASS gerçekten PASS'tır, ama sahte counterexample'lar çıkabilir.
- **Case splitting:** Bir modu sabitleyip (örneğin sadece okuma modu) her durumu ayrı ispatlamak.
- **Sembolik değişkenler:** Bütün elemanları izlemek yerine tek bir serbest elemanı izlemek (Ders 2'deki "izlenen eleman" yöntemi).
</details>

## E. Tipik uygulamalar

**E1. Bir FIFO'yu formal'da nasıl doğrularsın?**

<details><summary>Örnek cevap</summary>

İki grup property:
1. **Kontrol:** taşma ve boşken okuma olmaz, `full`/`empty` doğru zamanda yükselir, işaretçiler tutarlıdır.
2. **Veri bütünlüğü:** her eleman yazıldığı sırada ve değiştirilmeden çıkar.

Veri bütünlüğü için "izlenen eleman" yöntemini kullanırım: solver push edilen herhangi bir elemanı izlemeyi seçebilir; değeri ve önünde kaç eleman olduğu saklanır; eleman başa geldiğinde çıkışta o değer görünmek zorundadır. Solver her elemanı seçebildiği için tek kontrol bütün elemanları kapsar. Bütün içeriği bir scoreboard'da saklamaktan çok daha ucuzdur.

Cover'lar: FIFO dolar, aynı anda yazma ve okuma olur, izlenen eleman okunur. Tam ispat için genelde `count == wr_ptr - rd_ptr` gibi bir yardımcı gerekir. (Ders 2)
</details>

**E2. Bir hakemi (arbiter) nasıl doğrularsın?**

<details><summary>Örnek cevap</summary>

- **Karşılıklı dışlama:** aynı anda en fazla bir onay (`$onehot0(gnt)`).
- **Geçerlilik:** onay sadece istek yapana verilir (`gnt & ~req == 0`).
- **Açlık yok (fairness):** her istek eninde sonunda, ya da spec'teki sınır içinde (örneğin round-robin'de N çevrimde) onaylanır. Liveness olarak ya da sınırlı safety olarak yazılır.
- **İş kaybı yok:** istek varken boşta onay vermeme (work-conserving), spec gerektiriyorsa.
- **Cover'lar:** her istemci onay alabiliyor, bütün istemciler aynı anda istek yapabiliyor.
</details>

**E3. Bir durum makinesinde neleri kontrol edersin?**

<details><summary>Örnek cevap</summary>

Sadece geçerli kodlara girildiğini, sadece spec'teki geçişlerin yapıldığını, kilitlenme olmadığını (her durumdan çıkış var; liveness ya da sınırlı safety) ve her durumun ve her geçişin ulaşılabilir olduğunu (cover). Ulaşılamayan bir durum ya ölü koddur ya da bir hatanın işaretidir.
</details>

**E4. Sequential equivalence checking (SEC) nedir, ne zaman kullanılır?**

<details><summary>Örnek cevap</summary>

İki tasarımın aynı girişlere her zaman aynı çıkışları verdiğini ispatlamak. Kombinasyonel LEC'den farklı olarak register yapısı farklı olabilir (örneğin bir pipeline aşaması eklenmiş, clock gating eklenmiş, kod yeniden yazılmış). Kullanım alanları: bir optimizasyonun davranışı bozmadığını göstermek, clock gating doğrulaması, yeniden yazılmış RTL'in eskisine eşdeğerliği.

Teknik olarak bir miter kurulur: iki tasarım yan yana aynı girişlerle çalışır ve çıkışlarının hiç ayrışmadığı ispatlanır. Ders 3'teki `make equiv` tam olarak budur.
</details>

**E5. Formal ile başka hangi kontroller yapılabilir?**

<details><summary>Örnek cevap</summary>

- **Connectivity:** SoC'de sinyallerin doğru yerlere bağlandığı (çok sayıda bağlantıyı simülasyonsuz kontrol eder).
- **X-propagation:** reset edilmemiş register'lardan gelen X değerlerinin çıkışlara ulaşmadığı.
- **Register (CSR) kontrolleri:** okuma/yazma erişim kuralları, reset değerleri.
- **Güvenlik:** gizli bir verinin izinsiz bir çıkışa ulaşamadığı (information flow).
- **Unreachability:** kod coverage'ında ulaşılamayan satırları ispatlayıp kapsam dışı bırakmak.
</details>

## F. Kalite ve kapanış (sign-off)

**F1. Formal doğrulamanın bittiğini nasıl bilirsin?**

<details><summary>Örnek cevap</summary>

Bütün property'lerin PASS vermesi yetmez. Şunlara bakarım:
1. **Property kalitesi:** Testplan'daki her spec maddesi için en az bir property var mı?
2. **Cover:** Önemli bütün durumlara ulaşılabiliyor mu? Ulaşılamayan cover, vacuity ya da over-constraint demektir.
3. **İspat derinliği:** Sonuçlar tam ispat mı, bounded mı? Bounded ise derinlik yeterli mi?
4. **Checker coverage:** Property'ler tasarımın her kısmını gerçekten gözlemliyor mu? Proof core analizi ve mutation testing ile ölçerim. Yaşayan her mutantı inceleyip ya eşdeğer olduğunu ispatlar ya da onu yakalayan bir property eklerim.
</details>

**F2. Mutation testing nedir? Formal'da nasıl kullanılır?**

<details><summary>Örnek cevap</summary>

Tasarıma bilerek küçük hatalar (mutant) koyup property'lerin bunları yakalayıp yakalamadığına bakmak. Yakalanmayan (yaşayan) bir mutant ya property setinde bir boşluk ya da davranışı değiştirmeyen eşdeğer bir mutanttır. Eşdeğerlik bir miter ile ispatlanabilir.

Ders 3'te 13 mutantla üç property seti denendi: sadece kontrol property'leri 8/13, veri bütünlüğü eklenince 12/13 yakaladı; kalan tek mutant eşdeğerdi. Bir mutant ("hiç yazmayan FIFO") sadece cover'larla yakalandı. Endüstride Certitude, Jasper'ın coverage uygulaması ve açık kaynakta MCY bu işi yapar.
</details>

**F3. Checker yazarken tasarımın iç sinyallerini kullanmak neden risklidir?**

<details><summary>Örnek cevap</summary>

Checker tasarımın kendi sinyalini kullanırsa, tasarımın hatasını da devralır. Ders 3'te veri checker'ı tasarımın iç `pop` sinyaline güvendiğinde, "doluyken okumayı reddeden" hatayı kaçırdı: tasarım okumayı reddetti, checker de "okuma olmadı" sandı. Checker el sıkışmayı spec'ten (`rd_en && !empty`) hesaplayınca hata yakalandı. Checker, tasarımın neyi yapması **gerektiğini** spec'ten hesaplamalı.

İç sinyaller yine de kullanılabilir: yardımcı invariant'lar ve white-box kontroller için. Ama sonuç kontrolü (end-to-end) port'lar ve spec üzerinden yapılmalı.
</details>

**F4. Proof core nedir?**

<details><summary>Örnek cevap</summary>

Bir ispat için tasarımın gerçekten kullanılan kısmı. Hiçbir property'nin proof core'unda olmayan bir satır, hiçbir property'nin kontrol etmediği bir satırdır. Bu, property setindeki boşlukları mutation testing'den çok daha hızlı gösterir. JasperGold'un coverage uygulaması bunu raporlar.
</details>

## G. Deneyim ve yaklaşım soruları

**G1. Yeni bir blok için formal testplan'ı nasıl hazırlarsın?**

<details><summary>Örnek cevap</summary>

1. Spec'i okuyup bloğun arayüzlerini ve davranışını maddelere ayırırım.
2. Bloğun formal'a uygun olup olmadığına bakarım (kontrol ağırlıklı mı, durum uzayı makul mü).
3. Giriş kısıtlarını (assume) spec'ten çıkarırım, kaynağını belgelerim.
4. Her davranış maddesi için assertion'ları, her önemli senaryo için cover'ları yazarım.
5. Önce cover'ları çalıştırırım: ortamın gerçekçi davranışlara izin verdiğini görmek için.
6. Assertion'ları çalıştırıp counterexample'ları ayıklarım.
7. Tam ispat için gerekirse yardımcı invariant ve abstraction eklerim.
8. Kapanışta property kalitesini (proof core, mutation) ölçerim.
</details>

**G2. Simülasyon ekibi zaten testleri geçmişken formal neden hâlâ hata bulur?**

<details><summary>Örnek cevap</summary>

Simülasyon sadece üretilen senaryoları kontrol eder. Constrained-random bile, nadir bir olaylar dizisini (örneğin FIFO tam doluyken aynı çevrimde okuma, yazma ve reset gelmesi) kaçırabilir. Formal ise kısıtlara uyan bütün dizileri inceler, bu yüzden köşe durumlarını sistematik olarak bulur. Ders 3'teki "aynı anda yazma ve okumada wr_ptr ilerlemiyor" hatası buna tipik bir örnektir: rastgele testte nadiren ve geç ortaya çıkar, formal 5. çevrimde buldu.
</details>

**G3. Formal deneyimini anlat.**

<details><summary>Nasıl hazırlanılır</summary>

Bu soruya hazır cevap yoktur; kendi deneyimini anlatmalısın. Birkaç öneri:
- **Somut ol.** "Formal biliyorum" yerine: "FIFO'nun veri bütünlüğünü izlenen eleman yöntemiyle ispatladım; k-induction ilk denemede takıldı, counterexample'daki ulaşılamayan durumu inceleyip yardımcı invariant yazdım."
- **Ne yaptığını abartma.** Görüşmeci ayrıntı sorar. Kullanmadığın bir aracı kullanmış gibi anlatma; "Jasper'ı öğrenme amaçlı kullandım" demek dürüst ve yeterlidir.
- **Simülasyon deneyimini köprü olarak kullan.** UVM'de assertion (SVA) yazdıysan, gate-level simülasyon yaptıysan, bunlar formal'ın temelidir.
- **Bu kursu kanıt olarak göster.** Kendi hazırladığın ya da bitirdiğin çalışmaları (koşuları, sonuçları, mutation skorlarını) somut örnek olarak anlatabilirsin.
</details>

---

## SVA yazma soruları

Önce kendin yaz, sonra `sva_ornekleri.sv` ile karşılaştır. Sinyal adları dosyadakilerle aynı.

1. Her istek (`req`) 1 ile 3 çevrim arasında onaylanır (`gnt`).
2. İstek olmadan onay verilmez.
3. İstek, onaylanana kadar düşmez.
4. valid/ready el sıkışması (AXI kuralı): `valid` yükseldiyse `ready` gelene kadar `valid` düşmez ve `data` değişmez.
5. Hakem: aynı anda en fazla bir istemciye onay verilir (`gnts`).
6. Hakem: onay sadece istek yapan istemciye verilir (`reqs`, `gnts`).
7. Liveness: 0 numaralı istemcinin isteği eninde sonunda onaylanır.
8. Durum makinesi (`state`) sadece 0–4 arasındaki kodlara girer.
9. `start` geldikten sonra `done` gelene kadar `busy` yüksek kalır.
10. `done` tek çevrimlik bir darbedir.
11. `err` bir kez yükseldiyse resete kadar yüksek kalır.
12. `start`'ın yükselen kenarından tam 4 çevrim sonra `done` gelir.
13. Cover: art arda iki işlem (start ... done ... start ... done) gözlenebiliyor mu?
14. Cover: bir istek tam 3. çevrimde onaylanabiliyor mu (en kötü durum gecikmesi)?

<details><summary>Sık yapılan hatalar</summary>

- **2. soru:** `gnt |-> req` doğru. `req |-> gnt` yazarsan "her istek aynı çevrimde onaylanır" demiş olursun.
- **4. soru:** `|=>` kullanılmalı (bir sonraki çevrimde). `valid && !ready |-> valid` her zaman doğrudur ve hiçbir şey kontrol etmez.
- **7. soru:** `reqs[0] |-> ##[1:$] gnts[0]` yazmak yaygın bir hatadır. Assertion içindeki bir sequence varsayılan olarak zayıftır (weak): onay hiç gelmeyip sonsuza kadar beklenmesi bozulma sayılmaz, yani property açlığı hiçbir zaman yakalayamaz. Güçlü (strong) olması için `s_eventually` ya da `strong(##[1:$] gnts[0])` kullanılmalı.
- **9. soru:** `until` ile `until_with` farkı: `until_with`, `done`'ın geldiği çevrimde de `busy`'nin yüksek olmasını ister.
- **12. soru:** `start |-> ##4 done` yazarsan, `start` birkaç çevrim yüksek kalırsa her çevrim için ayrı bir `done` beklenir. Kenar (`$rose`) kullanmak niyeti doğru ifade eder.
</details>

## 60 dakikalık prova

Gerçek bir mülakata yakın bir prova için:
1. **10 dk:** A ve B bölümlerinden rastgele 4 soru, sesli cevapla.
2. **15 dk:** SVA yazma sorularından 4 tanesini kâğıda ya da editöre yaz.
3. **15 dk:** D bölümünden "undetermined çıktı, ne yaparsın?" sorusunu Ders 2'deki FIFO üzerinden, ekranı paylaşıyormuş gibi anlat: `make ctrl_noh`, counterexample, yardımcı invariant, `make ctrl`.
4. **10 dk:** E1 (FIFO) ya da E2 (hakem) için baştan bir doğrulama planı anlat.
5. **10 dk:** F ve G bölümlerinden 2 soru.
