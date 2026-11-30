// Ders 2: senkron bir FIFO (4 eleman, 8 bit).
//
// count, wr_ptr ve rd_ptr birbirinden bağımsız register'lardır. Aralarındaki ilişki
// tasarımın doğru çalışmasından kendiliğinden çıkar ama hiçbir yerde yazılı değildir.
// k-induction'ın neden takıldığını gösteren de tam olarak bu durum.
//
// fifo.sby'nin kullandığı define'lar:
//   DATA        - veri bütünlüğü kontrolünü (izlenen eleman) ekler
//   HELPER_CTRL - kontrol property'lerinin ispatı için yardımcı invariant (H1)
//   HELPER_DATA - veri bütünlüğü ispatı için yardımcı invariant'lar (H2, H3)
//   BUG     - aynı anda push ve pop gelirse wr_ptr ilerlemiyor (veri bozulması)
module fifo #(
    parameter int DW = 8,   // veri genişliği
    parameter int AW = 2    // adres genişliği; derinlik = 2**AW
) (
    input  logic          clk,
    input  logic          rst,
    input  logic          wr_en,
    input  logic [DW-1:0] wr_data,
    input  logic          rd_en,
    output logic [DW-1:0] rd_data,
    output logic          full,
    output logic          empty
);

    localparam int DEPTH = 1 << AW;

    logic [DW-1:0] mem [DEPTH];
    logic [AW-1:0] wr_ptr, rd_ptr;
    logic [AW:0]   count;

    wire push = wr_en && !full;    // doluyken yazma yok sayılır
    wire pop  = rd_en && !empty;   // boşken okuma yok sayılır

    assign full    = (count == DEPTH);
    assign empty   = (count == 0);
    assign rd_data = mem[rd_ptr];  // first-word fall-through: baştaki eleman hep çıkışta

    always_ff @(posedge clk) begin
        if (rst) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end else begin
            if (push) begin
                mem[wr_ptr] <= wr_data;
`ifdef BUG
                if (!pop)                  // HATA: aynı anda pop varsa wr_ptr ilerlemiyor
`endif
                wr_ptr <= wr_ptr + 1'b1;
            end
            if (pop)
                rd_ptr <= rd_ptr + 1'b1;
            count <= count + {{AW{1'b0}}, push} - {{AW{1'b0}}, pop};
        end
    end

`ifdef FORMAL
    // ---- Ortam ---------------------------------------------------------------
    logic f_past_valid = 1'b0;
    always_ff @(posedge clk) f_past_valid <= 1'b1;
    always_comb if (!f_past_valid) assume (rst);

    // ---- Kontrol property'leri ---------------------------------------------------
    always_ff @(posedge clk) if (f_past_valid) begin
        // C1: eleman sayısı kapasiteyi aşmaz.
        assert (count <= DEPTH);
        // C2: boşken iki işaretçi aynı yeri gösterir.
        if (empty) assert (wr_ptr == rd_ptr);
        // C3: doluyken de iki işaretçi aynı yeri gösterir (sarmışlardır).
        if (full)  assert (wr_ptr == rd_ptr);
    end

`ifdef DATA
    // ---- Veri bütünlüğü: "izlenen eleman" yöntemi ---------------------------------
    // Solver, push edilen elemanlardan herhangi birini izlemeyi seçebilir (f_pick serbest
    // bir giriştir). Seçilen elemanın değeri f_val'de, önünde kaç eleman olduğu f_ahead'de
    // tutulur. Eleman başa geldiğinde çıkışta f_val görünmek zorundadır. Solver her elemanı
    // seçebildiği için bu tek kontrol, bütün elemanlar için sıra ve veri doğruluğunu kanıtlar.
    (* anyseq *) wire f_pick;
    logic          f_tracking = 1'b0;
    logic [DW-1:0] f_val;
    logic [AW:0]   f_ahead;

    always_ff @(posedge clk) begin
        if (rst)
            f_tracking <= 1'b0;
        else begin
            if (f_tracking && pop) begin
                if (f_ahead == 0) f_tracking <= 1'b0;      // izlenen eleman çıktı
                else              f_ahead    <= f_ahead - 1'b1;
            end
            if (!f_tracking && push && f_pick) begin
                f_tracking <= 1'b1;
                f_val      <= wr_data;
                f_ahead    <= count - {{AW{1'b0}}, pop}; // bu çevrimde çıkan eleman öne sayılmaz
            end
        end
    end

    always_ff @(posedge clk) if (f_past_valid) begin
        // D1: izlenen eleman baştayken çıkışta onun değeri görünür.
        if (f_tracking && f_ahead == 0)
            assert (rd_data == f_val);
    end
`endif

    // ---- Yardımcı invariant'lar (k-induction için) ---------------------------------
    // Bunlar tasarımın gerçekte hep doğru olan ama hiçbir yerde yazılı olmayan
    // ilişkilerini açıkça söyler. Solver'ın "ulaşılamayan" durumlardan başlamasını engeller.
`ifdef HELPER_CTRL
    always_ff @(posedge clk) if (f_past_valid) begin
        // H1: işaretçilerin farkı eleman sayısına eşittir (2**AW modunda).
        assert (count[AW-1:0] == wr_ptr - rd_ptr);
    end
`endif
`ifdef DATA
`ifdef HELPER_DATA
    always_ff @(posedge clk) if (f_past_valid) begin
        // H2: izlenen eleman FIFO'nun içindedir.
        if (f_tracking) assert (f_ahead < count);
        // H3: izlenen elemanın değeri, bellekte olması gereken yerde durur.
        if (f_tracking) assert (mem[rd_ptr + f_ahead[AW-1:0]] == f_val);
    end
`endif
`endif

    // ---- Cover'lar --------------------------------------------------------------
    always_ff @(posedge clk) if (f_past_valid) begin
        cover (full);                                   // FIFO dolabiliyor mu?
        cover (push && pop);                            // aynı çevrimde yazma ve okuma
`ifdef DATA
        cover (f_tracking && f_ahead == 0 && pop);      // izlenen eleman okunabiliyor mu?
`endif
    end
`endif

endmodule
