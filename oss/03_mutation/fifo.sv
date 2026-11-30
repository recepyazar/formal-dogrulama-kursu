// Ders 3: Ders 2'deki FIFO'nun aynısı (4 eleman, 8 bit), bu sefer hatasız.
// mutate.py bu dosyanın bozulmuş kopyalarını (mutant) üretir ve property'lerin
// her bozulmayı yakalayıp yakalamadığına bakar.
//
// Property setleri (define'larla açılır):
//   (her zaman) CTRL - iç işaretçiler ve sayaç üzerine kontrol property'leri + cover'lar
//   DATA            - izlenen eleman yöntemiyle veri bütünlüğü
//   DATA_RTL        - DATA ile birlikte: checker'ı port'lar yerine tasarımın iç push/pop
//                     sinyalleriyle besler (RTL'den kopyalanmış checker; bilerek kötü örnek)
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

    wire push = wr_en && !full;
    wire pop  = rd_en && !empty;

    assign full    = (count == DEPTH);
    assign empty   = (count == 0);
    assign rd_data = mem[rd_ptr];

    always_ff @(posedge clk) begin
        if (rst) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end else begin
            if (push) begin
                mem[wr_ptr] <= wr_data;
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

    // Checker'ın el sıkışma sinyalleri. Doğru yöntem: port'lardan ve spec'ten türet
    // ("doluyken yazma, boşken okuma kabul edilmez"). Böylece tasarımın iç push/pop
    // sinyallerindeki bir hata checker'a taşınmaz.
`ifdef DATA_RTL
    wire f_push = push;   // KÖTÜ ÖRNEK: checker tasarımın kendi sinyaline güveniyor
    wire f_pop  = pop;
`else
    wire f_push = wr_en && !full;
    wire f_pop  = rd_en && !empty;
`endif

    // ---- CTRL: kontrol property'leri ----------------------------------------------
    always_ff @(posedge clk) if (f_past_valid) begin
        assert (count <= DEPTH);                  // C1
        if (empty) assert (wr_ptr == rd_ptr);     // C2
        if (full)  assert (wr_ptr == rd_ptr);     // C3
    end

    always_ff @(posedge clk) if (f_past_valid) begin
        cover (full);                             // FIFO dolabiliyor mu?
        cover (f_push && f_pop);                  // aynı çevrimde yazma ve okuma
    end

`ifdef DATA
    // ---- DATA: izlenen eleman (Ders 2) ------------------------------------------
    (* anyseq *) wire f_pick;
    logic          f_tracking = 1'b0;
    logic [DW-1:0] f_val;
    logic [AW:0]   f_ahead;

    always_ff @(posedge clk) begin
        if (rst)
            f_tracking <= 1'b0;
        else begin
            if (f_tracking && f_pop) begin
                if (f_ahead == 0) f_tracking <= 1'b0;
                else              f_ahead    <= f_ahead - 1'b1;
            end
            if (!f_tracking && f_push && f_pick) begin
                f_tracking <= 1'b1;
                f_val      <= wr_data;
                f_ahead    <= count - {{AW{1'b0}}, f_pop};
            end
        end
    end

    always_ff @(posedge clk) if (f_past_valid) begin
        if (f_tracking && f_ahead == 0)
            assert (rd_data == f_val);            // D1
        cover (f_tracking && f_ahead == 0 && f_pop);
    end
`endif

`endif

endmodule
