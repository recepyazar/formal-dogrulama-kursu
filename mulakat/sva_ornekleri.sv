// Mülakatta "şunu SVA ile yaz" diye sorulan klasik property'ler.
// Her property'nin üstünde sorusu var; README.md'deki "SVA yazma soruları" bölümüyle aynı sırada.
// Dosya tek başına derlenebilir: verilator --lint-only --assert -Wno-UNUSEDSIGNAL sva_ornekleri.sv
module sva_ornekleri (
    input logic       clk,
    input logic       rst_n,
    // istek/onay (request/grant)
    input logic       req,
    input logic       gnt,
    // valid/ready el sıkışması
    input logic       valid,
    input logic       ready,
    input logic [7:0] data,
    // dört istemcili hakem (arbiter)
    input logic [3:0] reqs,
    input logic [3:0] gnts,
    // durum makinesi
    input logic [2:0] state,
    // genel sinyaller
    input logic       start,
    input logic       done,
    input logic       busy,
    input logic       err
);

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst_n);

    // 1. Her istek 1 ile 3 çevrim arasında onaylanır.
    AST_gnt_within_3: assert property (req |-> ##[1:3] gnt);

    // 2. İstek olmadan onay verilmez.
    AST_no_gnt_without_req: assert property (gnt |-> req);

    // 3. İstek, onaylanana kadar düşmez.
    AST_req_held_until_gnt: assert property (req && !gnt |=> req);

    // 4. valid/ready (AXI kuralı): valid yükseldiyse ready gelene kadar valid düşmez
    //    ve veri değişmez.
    AST_valid_held:  assert property (valid && !ready |=> valid);
    AST_data_stable: assert property (valid && !ready |=> $stable(data));

    // 5. Hakem: aynı anda en fazla bir istemciye onay verilir (one-hot ya da sıfır).
    AST_gnt_onehot0: assert property ($onehot0(gnts));

    // 6. Hakem: onay sadece istek yapan istemciye verilir.
    AST_gnt_subset_of_req: assert property ((gnts & ~reqs) == '0);

    // 7. Liveness: her istek eninde sonunda onaylanır (açlık yok).
    //    s_eventually güçlü (strong) bir operatördür: sınırsız ispat gerektirir, BMC ile
    //    sadece çürütülebilir.
    AST_no_starvation: assert property (reqs[0] |-> s_eventually gnts[0]);

    // 8. Durum makinesi sadece geçerli kodlara girer (0..4).
    AST_legal_state: assert property (state <= 3'd4);

    // 9. start geldikten sonra done gelene kadar busy yüksek kalır.
    AST_busy_until_done: assert property (start |=> busy until_with done);

    // 10. done tek çevrimlik bir darbedir.
    AST_done_pulse: assert property (done |=> !done);

    // 11. err bir kez yükseldiyse resete kadar yüksek kalır (yapışkan bayrak).
    AST_err_sticky: assert property (err |=> err);

    // 12. start yükselen kenarından sonra tam 4. çevrimde done gelir.
    AST_done_after_4: assert property ($rose(start) |-> ##4 done);

    // 13. Cover: art arda iki işlem (start ... done ... start ... done) gözlenebiliyor mu?
    COV_back_to_back: cover property (start ##[1:$] done ##[1:$] start ##[1:$] done);

    // 14. Cover: istek tam 3. çevrimde onaylanabiliyor mu (en kötü durum gecikmesi)?
    COV_worst_latency: cover property (req && !gnt ##1 req && !gnt ##1 req && !gnt ##1 gnt);

endmodule
