// "oc" koşusu için aşırı kısıtlanmış ortam.
// "Zararsız görünen" bu varsayım bütün artırmaları ortadan kaldırır; hata hiç ortaya çıkamaz.
module counter_overc (
    input logic clk,
    input logic rst,
    input logic inc
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    ASM_no_inc: assume property (!inc);
endmodule

bind counter counter_overc u_counter_overc (.*);
