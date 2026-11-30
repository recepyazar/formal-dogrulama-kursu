# Ders 2 çözümleri (SymbiYosys)

Her çözüm SymbiYosys ile çalıştırılıp doğrulandı.

## 1. Induction counterexample'ı okumak

`ctrl_noh` koşusunun induction izi şöyle:

| Çevrim | count | wr_ptr | rd_ptr | rd_en | empty |
|---|---|---|---|---|---|
| ilk çevrimler (hiçbir şey olmuyor) | 1 | 0 | 1 | 0 | 0 |
| okuma çevrimi | 1 | 0 | 1 | **1** | 0 |
| bozulma | **0** | 0 | **2** | 0 | **1** |

- **Neden ulaşılamaz:** FIFO'da 1 eleman var, ama gerçek bir FIFO'da bu durumda `wr_ptr == rd_ptr + 1` olur. Burada `wr_ptr = 0`, `rd_ptr = 1`, yani fark 4 modunda 3. Eleman sayısıyla işaretçilerin farkı uyuşmuyor.
- **Neden assertion'lar bunu fark etmiyor:** C1 (`count <= 4`) sağlanıyor. FIFO ne boş ne dolu olduğu için C2 ve C3'ün ön koşulları gerçekleşmiyor.
- **C2 neden bozuluyor:** Bir okuma geliyor, `count` 0'a iniyor, `rd_ptr` 2'ye çıkıyor. FIFO boş ama `wr_ptr (0) != rd_ptr (2)`.

Solver'ın ilk çevrimleri hiçbir şey yapmadan geçirmesine dikkat et. Bu, 2. alıştırmanın cevabının ipucu.

## 2. Derinliği 30'a çıkarmak

Induction **yine takılır** (UNKNOWN). Sebebi: ulaşılamayan durum (count=1, wr_ptr=0, rd_ptr=1) hiçbir giriş gelmezse olduğu gibi kalır. Solver bu durumda istediği kadar bekleyip son çevrimde okuma yapabilir. Derinlik ne olursa olsun aynı iz bulunur.

**Genel kural:** Ulaşılamayan bir durum kendi kendini koruyabiliyorsa (giriş gelmeyince değişmiyorsa), derinliği artırmak induction'ı kurtarmaz. Yardımcı invariant gerekir. Derinliği artırmak, sadece ulaşılamayan durumlardan çıkış birkaç çevrim sürüyorsa işe yarar.

## 3. Yardımcı invariant'ı yazmak

1. alıştırmada bozuk olan ilişki, eleman sayısı ile işaretçilerin farkı. Doğru FIFO'da her zaman:

```systemverilog
assert (count[AW-1:0] == wr_ptr - rd_ptr);
```

`count` 0 ile 4 arasında, işaretçiler ise 2 bit (0–3). Bu yüzden karşılaştırma 4 modunda yapılıyor: `count`'un alt 2 biti alınıyor ve 2 bitlik çıkarma zaten 4 modunda sarıyor. FIFO doluyken (count = 4) alt 2 bit 0'dır, işaretçiler de eşittir. İlişki burada da tutar.

Concurrent SVA karşılığı:
```systemverilog
AST_ptr_count: assert property (count[AW-1:0] == wr_ptr - rd_ptr);
```

Bu satırla `ctrl` koşusu PASS olur.

## 4. Hatayı kontrol property'leriyle yakalamak

`-DBUG` ile, veri kontrolü olmadan BMC derinliği 12: **FAIL**, 5. adımda, **C2** bozuluyor.

Hatalı tasarımda aynı anda yazma ve okuma gelince `wr_ptr` ilerlemiyor. Eleman sayısı değişmiyor ama işaretçilerin farkı bir azalıyor. Sonunda FIFO boşaldığında işaretçiler eşit olmuyor ve C2 bozuluyor.

Veri kontrolü (D1) de aynı adımda yakalıyor. Avantajı şu:
- C2 "işaretçiler tutarsız" der. Bunun neden önemli olduğunu sen çıkarırsın.
- D1 doğrudan "kullanıcının yazdığı veri yanlış çıktı" der. Hatanın etkisini gösterir.
- Bazı hatalar işaretçi ilişkisini bozmadan veriyi bozar (örneğin yanlış adrese yazmak). Onları sadece veri kontrolü yakalar.

Bu yüzden FIFO, bellek ve kuyruk gibi yapılarda veri bütünlüğü kontrolü her zaman eklenir.

## 5. BMC maliyeti

Bu makinede ölçülen süreler (yices, veri bütünlüğü dahil):

| Koşu | Süre |
|---|---|
| BMC derinlik 10 | yaklaşık 2 s |
| BMC derinlik 12 | yaklaşık 7 s |
| BMC derinlik 15 | yaklaşık 50 s |
| BMC derinlik 20 | yaklaşık 22 dakika |
| Yardımcılarla tam ispat (`data`) | yaklaşık 2 s |

BMC'de her ek çevrim, solver'ın aradığı giriş dizilerinin sayısını katlar. Bellek (`mem`) içeren tasarımlarda bu daha da hızlı büyür. Tam ispat ise sadece k = 10 çevrimlik iki problemi çözer, derinlik büyümez.

**Mülakat cevabı:** "BMC'yi hata bulmak için kullanırım. Sınırsız garanti gerekiyorsa derinliği büyütmek yerine induction ya da PDR ile tam ispata giderim ve gerekirse yardımcı invariant yazarım."

## 6. `f_pick` neden serbest

Formal'da serbest bir giriş, solver'ın **her olası değeri** denemesi demektir. `f_pick` serbest olduğu için solver herhangi bir push'u izlemeye başlayabilir: 1. elemanı, 3. elemanı, FIFO doluyken gelen son elemanı, aynı anda okuma olurken yazılanı.

D1 "izlenen eleman doğru çıkar" diyor. Solver bu property'yi bozan bir eleman arıyor ve bulamıyor. Her eleman izlenebilir olduğu için, bulamaması "hiçbir eleman yanlış çıkmaz" demektir.

Simülasyonda aynı şeyi bir scoreboard ile, her elemanı bir kuyrukta saklayarak yaparsın. Formal'da bütün elemanları saklamak durum uzayını patlatır. Tek bir serbest izlenen eleman aynı garantiyi çok daha ucuza verir.
