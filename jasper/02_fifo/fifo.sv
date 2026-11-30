// Ders 2 (JasperGold): oss/02_fifo'daki senkron FIFO'nun aynısı (4 eleman, 8 bit).
// Burada sadece RTL var; property'ler ayrı dosyalarda ve `bind` ile bağlanıyor.
//
// BUGGY = 1 olursa aynı anda push ve pop gelince wr_ptr ilerlemez (veri bozulması).
// top_bug.sv FIFO'yu BUGGY = 1 ile kullanır.
module fifo #(
    parameter int DW    = 8,   // veri genişliği
    parameter int AW    = 2,   // adres genişliği; derinlik = 2**AW
    parameter bit BUGGY = 0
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
    assign rd_data = mem[rd_ptr];  // first-word fall-through

    always_ff @(posedge clk) begin
        if (rst) begin
            wr_ptr <= '0;
            rd_ptr <= '0;
            count  <= '0;
        end else begin
            if (push) begin
                mem[wr_ptr] <= wr_data;
                if (!(BUGGY && pop))       // BUGGY: aynı anda pop varsa wr_ptr ilerlemiyor
                    wr_ptr <= wr_ptr + 1'b1;
            end
            if (pop)
                rd_ptr <= rd_ptr + 1'b1;
            count <= count + {{AW{1'b0}}, push} - {{AW{1'b0}}, pop};
        end
    end

endmodule
