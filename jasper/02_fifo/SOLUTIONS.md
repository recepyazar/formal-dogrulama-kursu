# Ders 2 çözümleri (JasperGold)

Bu çözümlerin mantığı, `oss/02_fifo` kolunda SymbiYosys ile doğrulanan sonuçlarla aynıdır (bkz. `../../oss/02_fifo/SOLUTIONS.md`). Jasper'daki ayrıntılar (çevrim numaraları, hangi property'nin önce cex vereceği) sürüme göre küçük farklar gösterebilir.

## 1. Hatanın başladığı çevrim

Counterexample'da önce birkaç yazma ile FIFO'ya eleman konur. Hata, **aynı çevrimde hem `push` hem `pop`** olduğunda başlar: `rd_ptr` bir ilerler, `count` değişmez, ama `wr_ptr` ilerlemez. Bu çevrimden sonra `wr_ptr - rd_ptr` ile `count` uyuşmaz. Bir sonraki yazma, henüz okunmamış bir elemanın üstüne yazar.

SymbiYosys'te hata resetten sonra 5. adımda görünüyor. Jasper da benzer derinlikte, en kısa izi gösterir.

## 2. DEPTH = 4

Sonuç büyük ihtimalle **undetermined (bounded 4)** olur. Hatanın görünmesi için birkaç yazma, aynı anda bir yazma-okuma ve ardından bozulan verinin başa gelmesi gerekir. SymbiYosys'te bu 5 adım sürüyor, yani 4 çevrimlik bir arama hatayı göremez. Ders 1'deki "proof depth" konusunun tekrarı.

## 3. Bozuk yardımcı invariant

`count[AW-1:0] == wr_ptr + rd_ptr` yazarsan `AST_H1_ptr_count` **cex** verir. Örneğin bir yazmadan sonra `count = 1`, `wr_ptr = 1`, `rd_ptr = 0` olur ve 1 = 1 + 0 tutar, ama bir okumadan sonra `count = 0`, `wr_ptr = 1`, `rd_ptr = 1` olur ve 0 ≠ 2.

**Ders:** Yardımcı invariant da bir assertion'dır ve ispatlanır. Yanlış bir yardımcı, diğer property'leri sahte biçimde "kurtaramaz", çünkü kendisi FAIL verir. Bu yüzden assumption yerine assertion olarak yazılır.

Dikkat: Aynı yanlış ilişkiyi `assume property` olarak yazsaydın, solver onu bozan bütün durumları yasaklardı. Bu da Ders 1'deki over-constraint'in tehlikeli bir örneği olurdu: gerçek davranışlar elenir, her şey boş yere proven çıkar.

## 4. `stopat` olmadan

`f_pick` hiçbir yerden sürülmediği için, Jasper'ın sürülmeyen sinyallere nasıl davrandığına bağlı olarak iki şeyden biri olur:
- Jasper sürülmeyen sinyali sabit bir değer (genelde 0) kabul ederse, hiçbir eleman izlenmez. `COV_tracked_out` **unreachable** olur ve `AST_D1_data` **vacuous** biçimde proven çıkar.
- Jasper sürülmeyen sinyali zaten serbest kabul ederse, sonuç değişmez.

Birinci durum, Ders 1'deki vacuity'nin başka bir kılığı. Cover'ı yazmamış olsaydın, veri bütünlüğü "proven" görünürdü ama hiçbir şey kontrol edilmemiş olurdu. Serbest bırakılması gereken sinyalleri `stopat` ile açıkça belirtmek ve her önemli kontrolün ön koşuluna bir cover yazmak bu yüzden iyi bir alışkanlıktır.
