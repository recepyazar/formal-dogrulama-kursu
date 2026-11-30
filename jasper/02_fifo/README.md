# Ders 2 (JasperGold): FIFO, yardımcı invariant'lar ve veri bütünlüğü

**Araç:** JasperGold · **Süre:** 1–2 saat · **Ön koşul:** `../../oss/02_fifo` dersi (kavramlar orada ayrıntılı anlatılıyor), Jasper lisansı olan bir sunucu

Tasarım ve kavramlar `oss/02_fifo` ile aynı: k-induction'ın neden takıldığı, yardımcı invariant'lar ve "izlenen eleman" yöntemiyle veri bütünlüğü. Burada aynı property'leri concurrent SVA ile yazıyor, `bind` ile bağlıyor ve Jasper'da çalıştırıyorsun.

> Bu dosyalar Jasper'da henüz çalıştırılmadı; SystemVerilog sözdizimi Verilator ile kontrol edildi. Bir Tcl komutu sunucundaki Jasper sürümünde hata verirse, hata mesajına ve Jasper'ın kendi yardımına (`help <komut>`) göre küçük bir düzeltme gerekebilir.

## Çalıştırma

```
cd jasper/02_fifo
jg -batch ctrl.tcl        # konsolda çalıştırır, özeti yazar
jg ctrl.tcl               # GUI'de açar
```

## Dosyalar

| Dosya | İçerik |
|---|---|
| `fifo.sv` | Sadece RTL. `BUGGY = 1` olursa aynı anda yazma ve okumada `wr_ptr` ilerlemez |
| `top_bug.sv` | FIFO'yu `BUGGY = 1` ile kullanan üst modül |
| `fifo_ctrl_props.sv` | Kontrol property'leri C1–C3 ve cover'lar |
| `fifo_helper_ctrl.sv` | Yardımcı invariant H1 |
| `fifo_data_props.sv` | Veri bütünlüğü (izlenen eleman, D1) ve isteğe bağlı H2, H3 |
| `bind_data.sv`, `bind_data_helpers.sv` | Veri property'lerini yardımcısız ya da yardımcılarla bağlar |
| `common.tcl` | Ortak Jasper akışı |
| `ctrl.tcl`, `ctrl_helper.tcl`, `data.tcl`, `data_helper.tcl`, `bug.tcl` | Beş koşu |
| `SOLUTIONS.md` | Alıştırmaların çözümleri |

## Yeni iki teknik

**1. `bind` ile iç sinyallere erişmek.** Property modüllerinin port'ları (`wr_ptr`, `rd_ptr`, `count`, `mem`, `push`, `pop`) FIFO'nun **iç** sinyalleriyle aynı adı taşıyor. `bind fifo ... (.*)` bunları adlarıyla bağlıyor. RTL'e tek satır dokunmadan iç duruma dair property yazabiliyorsun.

**2. `stopat` ile serbest değişken.** İzlenen elemanı seçen `f_pick` sinyali hiçbir yerden sürülmüyor. `common.tcl`'deki `stopat` komutu onu solver'a bırakıyor: solver her çevrimde onu istediği gibi 0 ya da 1 yapabiliyor. SymbiYosys'teki `(* anyseq *)` özelliğinin Jasper karşılığı bu. Aynı komut büyük tasarımlarda bir sinyali "kesip" serbest bırakmak (cut point) için de kullanılır.

## Beş koşu ve beklenen sonuçlar

| Koşu | Ne | Beklenen | Not |
|---|---|---|---|
| `ctrl.tcl` | Kontrol property'leri, yardımcı yok | **proven** ya da **undetermined** | Aşağıdaki "Jasper'ın motorları" bölümüne bak. |
| `ctrl_helper.tcl` | + H1 | **proven** | H1 ulaşılamayan durumları eler. |
| `data.tcl` | + veri bütünlüğü, sadece H1 | **proven** ya da **undetermined** | Aynı not. |
| `data_helper.tcl` | + H2, H3 | **proven** | Veri bütünlüğü tam ispat. |
| `bug.tcl` | Hatalı FIFO, 12 çevrimle sınırlı | `AST_D1_data` ve `AST_empty_ptrs` **cex** | GUI'de aynı anda yazma ve okumanın olduğu çevrimi bul. |

Cover'lar (`COV_full`, `COV_push_pop`, `COV_tracked_out`) bütün düzgün koşularda **covered** olmalı.

## Jasper'ın motorları ve yardımcı invariant'lar

`oss/02_fifo`'da SymbiYosys'in k-induction motoru yardımcısız ispatı tamamlayamadı, IC3/PDR motoru ise tamamladı. Jasper varsayılan olarak birçok motoru paralel çalıştırır ve bunların bir kısmı PDR benzeridir. Bu yüzden `ctrl.tcl` ve `data.tcl` Jasper'da **yardımcısız da proven** çıkabilir. Bu küçük FIFO için beklenen bir durum.

Ders yine de önemli. Gerçek tasarımlarda (büyük bellekler, derin pipeline'lar) motorlar invariant'ları bulamaz ve sonuç **undetermined** kalır. O zaman yapılacak şey bu dersteki gibi:
1. Undetermined property'nin induction counterexample'ını incele.
2. Başlangıç durumunun gerçekte ulaşılabilir olup olmadığına karar ver.
3. Ulaşılamıyorsa, o durumu eleyen bir yardımcı invariant yaz. Yardımcı da ispatlanmalı.

Jasper'da ispatlanmış bir assertion'ın diğer ispatlarda nasıl kullanılacağını ve hangi motorların çalışacağını belirleyen seçenekler var. Adları sürüme göre değişebildiği için sunucundaki Jasper'da `help prove` ve "helper" araması ile kontrol et.

## Alıştırmalar

Çözümler: `SOLUTIONS.md`.

1. `bug.tcl`'in counterexample'ını GUI'de aç. `push`, `pop`, `wr_ptr`, `rd_ptr` ve `count` sinyallerini ekle. Hatanın başladığı çevrimi bul.
2. `bug.tcl`'de `set DEPTH 12` satırını `set DEPTH 4` yap. Sonuç ne olur? Neden?
3. `fifo_helper_ctrl.sv` içindeki H1'i bilerek bozuk yaz (örneğin `count[AW-1:0] == wr_ptr + rd_ptr`). `ctrl_helper.tcl` ne gösterir? Bu, yardımcı invariant'ın neden "hile" olmadığını gösteriyor.
4. `common.tcl`'deki `stopat` satırlarını yorum satırı yap ve `data.tcl`'i çalıştır. `COV_tracked_out` ne olur? Neden?
