#!/usr/bin/env python3
"""Ders 3: fifo.sv üzerinde mutation testing.

Her mutant, fifo.sv içindeki tek bir satır parçasının değiştirilmesiyle üretilir.
Her mutant iki koşuyla denenir:
  - bmc  : assertion'lar (BMC, derinlik 10)
  - cover: cover'lar     (derinlik 10)
Bir mutant şu durumlarda "öldürülmüş" (yakalanmış) sayılır:
  - bir assertion bozulursa, ya da
  - bir cover'a artık ulaşılamıyorsa (tasarım bir şeyi hiç yapamaz hale gelmiştir).

Kullanım:
  python3 mutate.py                 # üç property setinin hepsi
  python3 mutate.py ctrl data       # sadece seçilen setler
  python3 mutate.py -j 8 data       # 8 paralel iş
  python3 mutate.py --equiv M12     # mutant orijinale eşdeğer mi? (miter ile tam ispat)
"""
import argparse
import concurrent.futures as cf
import pathlib
import re
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
SRC = HERE / "fifo.sv"
RUNS = HERE / "runs"
DEPTH = 10

# Property setleri: ad -> (açıklama, yosys define'ları)
SETS = {
    "ctrl":     ("Kontrol property'leri + cover'lar", ""),
    "data_rtl": ("+ veri bütünlüğü, checker RTL'in iç sinyallerinden besleniyor", "-DDATA -DDATA_RTL"),
    "data":     ("+ veri bütünlüğü, checker port'lardan (spec'ten) besleniyor", "-DDATA"),
}

# Mutantlar: (kimlik, açıklama, orijinal metin, yeni metin)
MUTANTS = [
    ("M01", "full bir eksik: 3 elemanda dolu",
     "assign full    = (count == DEPTH);", "assign full    = (count == DEPTH - 1);"),
    ("M02", "empty yanlış: 1 elemanda boş",
     "assign empty   = (count == 0);", "assign empty   = (count == 1);"),
    ("M03", "doluyken de yazıyor",
     "wire push = wr_en && !full;", "wire push = wr_en;"),
    ("M04", "boşken de okuyor",
     "wire pop  = rd_en && !empty;", "wire pop  = rd_en;"),
    ("M05", "çıkış yanlış işaretçiden okunuyor",
     "assign rd_data = mem[rd_ptr];", "assign rd_data = mem[wr_ptr];"),
    ("M06", "yazılan veri ters çevriliyor",
     "mem[wr_ptr] <= wr_data;", "mem[wr_ptr] <= ~wr_data;"),
    ("M07", "veri yanlış adrese yazılıyor",
     "mem[wr_ptr] <= wr_data;", "mem[rd_ptr] <= wr_data;"),
    ("M08", "aynı anda okuma varsa wr_ptr ilerlemiyor (Ders 2 hatası)",
     "wr_ptr <= wr_ptr + 1'b1;", "if (!pop) wr_ptr <= wr_ptr + 1'b1;"),
    ("M09", "sayaç hiç azalmıyor",
     "count <= count + {{AW{1'b0}}, push} - {{AW{1'b0}}, pop};",
     "count <= count + {{AW{1'b0}}, push};"),
    ("M10", "doluyken okuma da engelleniyor",
     "wire pop  = rd_en && !empty;", "wire pop  = rd_en && !empty && !full;"),
    ("M11", "hiç yazmıyor",
     "wire push = wr_en && !full;", "wire push = 1'b0;"),
    ("M12", "sayaç ifadesi yeniden sıralanmış (eşdeğer mutant)",
     "count <= count + {{AW{1'b0}}, push} - {{AW{1'b0}}, pop};",
     "count <= count - {{AW{1'b0}}, pop} + {{AW{1'b0}}, push};"),
    ("M13", "rd_ptr reset değeri yanlış",
     "rd_ptr <= '0;", "rd_ptr <= 2'd1;"),
]

SBY_TEMPLATE = """[tasks]
bmc
cover

[options]
bmc:   mode bmc
cover: mode cover
depth {depth}

[engines]
smtbmc yices

[script]
read -formal -sv {defines} fifo.sv
prep -top fifo

[files]
fifo.sv
"""


def mutate(text, old, new):
    if text.count(old) != 1:
        sys.exit(f"mutasyon noktası tam bir kez bulunmalı: {old!r}")
    return text.replace(old, new)


def run_one(set_name, defines, mid, source):
    """Bir mutantı (ya da mid == 'orijinal' için hatasız tasarımı) çalıştırır."""
    d = RUNS / set_name / mid
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    (d / "fifo.sv").write_text(source)
    (d / "t.sby").write_text(SBY_TEMPLATE.format(depth=DEPTH, defines=defines))
    subprocess.run(["sby", "-f", "t.sby"], cwd=d, capture_output=True)

    lines = source.splitlines()
    reasons = []
    bmc_log = (d / "t_bmc" / "logfile.txt").read_text() if (d / "t_bmc" / "logfile.txt").exists() else ""
    for m in re.finditer(r"summary:\s+failed assertion .*?fifo\.sv:(\d+)", bmc_log):
        reasons.append("assert: " + lines[int(m.group(1)) - 1].strip())
    cov_log = (d / "t_cover" / "logfile.txt").read_text() if (d / "t_cover" / "logfile.txt").exists() else ""
    for m in re.finditer(r"summary:\s+fifo\._witness_\.\S+cover\S* at fifo\.sv:(\d+)", cov_log):
        reasons.append("ulaşılamayan cover: " + lines[int(m.group(1)) - 1].strip())
    statuses = [(d / f"t_{t}" / "status").read_text().split()[0]
                if (d / f"t_{t}" / "status").exists() else "HATA" for t in ("bmc", "cover")]
    if "HATA" in statuses or "ERROR" in statuses:
        reasons.append("araç hatası: " + str(d))
    return mid, reasons


MITER = """// Orijinal ve mutant aynı girişlerle yan yana çalışır; çıkışları hiç ayrışmamalı.
module miter (
    input logic       clk,
    input logic       rst,
    input logic       wr_en,
    input logic [7:0] wr_data,
    input logic       rd_en
);
    logic [7:0] rd_data_a, rd_data_b;
    logic       full_a, full_b, empty_a, empty_b;

    fifo_orig a (.clk, .rst, .wr_en, .wr_data, .rd_en, .rd_data(rd_data_a), .full(full_a), .empty(empty_a));
    fifo_mut  b (.clk, .rst, .wr_en, .wr_data, .rd_en, .rd_data(rd_data_b), .full(full_b), .empty(empty_b));

    logic f_past_valid = 1'b0;
    always_ff @(posedge clk) f_past_valid <= 1'b1;
    always_comb if (!f_past_valid) assume (rst);

    always_ff @(posedge clk) if (f_past_valid) begin
        assert (full_a == full_b);
        assert (empty_a == empty_b);
        // Boş bir FIFO'nun çıkışı tanımsızdır (yazılmamış bellek), sadece doluyken karşılaştır.
        if (!empty_a) assert (rd_data_a == rd_data_b);
    end
endmodule
"""

MITER_SBY = """[options]
mode prove

[engines]
abc pdr

[script]
read -formal -sv fifo_orig.sv fifo_mut.sv miter.sv
prep -top miter

[files]
fifo_orig.sv
fifo_mut.sv
miter.sv
"""


def strip_formal(text):
    """`ifdef FORMAL ... `endif bloğunu çıkarır: miter sadece RTL davranışını karşılaştırır."""
    start = text.index("`ifdef FORMAL")
    end = text.index("endmodule")
    return text[:start] + text[end:]


def equiv(mid):
    entry = next((m for m in MUTANTS if m[0] == mid), None)
    if entry is None:
        sys.exit(f"bilinmeyen mutant: {mid}")
    _, desc, old, new = entry
    original = strip_formal(SRC.read_text())
    d = RUNS / "equiv" / mid
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    (d / "fifo_orig.sv").write_text(original.replace("module fifo", "module fifo_orig", 1))
    (d / "fifo_mut.sv").write_text(mutate(original, old, new).replace("module fifo", "module fifo_mut", 1))
    (d / "miter.sv").write_text(MITER)
    (d / "t.sby").write_text(MITER_SBY)
    subprocess.run(["sby", "-f", "t.sby"], cwd=d, capture_output=True)
    status = (d / "t" / "status").read_text().split()[0] if (d / "t" / "status").exists() else "HATA"
    verdict = {"PASS": "EŞDEĞER (çıkışlar hiçbir girişte ayrışmıyor)",
               "FAIL": "EŞDEĞER DEĞİL (ayrışan iz: " + str((d / "t" / "engine_0" / "trace.vcd").relative_to(HERE)) + ")"}
    print(f"{mid} ({desc}): {verdict.get(status, 'araç hatası: ' + str(d))}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("sets", nargs="*", help="ctrl, data_rtl, data (varsayılan: hepsi)")
    ap.add_argument("-j", "--jobs", type=int, default=4)
    ap.add_argument("--equiv", metavar="MUTANT", help="mutantın orijinale eşdeğer olup olmadığını ispatla")
    args = ap.parse_args()
    if args.equiv:
        if shutil.which("sby") is None:
            sys.exit("sby bulunamadı: önce 'source <oss-cad-suite>/environment' çalıştır")
        equiv(args.equiv)
        return
    args.sets = args.sets or list(SETS)
    unknown = [s for s in args.sets if s not in SETS]
    if unknown:
        ap.error(f"bilinmeyen set: {', '.join(unknown)} (seçenekler: {', '.join(SETS)})")
    if shutil.which("sby") is None:
        sys.exit("sby bulunamadı: önce 'source <oss-cad-suite>/environment' çalıştır")

    original = SRC.read_text()
    descriptions = {mid: desc for mid, desc, _, _ in MUTANTS}
    summary = []
    for set_name in args.sets:
        title, defines = SETS[set_name]
        print(f"\n=== {set_name}: {title} ===")

        _, base_reasons = run_one(set_name, defines, "orijinal", original)
        if base_reasons:
            sys.exit("Hatasız tasarım bu property setinde geçmiyor, önce onu düzelt:\n  "
                     + "\n  ".join(base_reasons))

        with cf.ThreadPoolExecutor(args.jobs) as pool:
            futures = [pool.submit(run_one, set_name, defines, mid, mutate(original, old, new))
                       for mid, _, old, new in MUTANTS]
            results = dict(f.result() for f in futures)

        killed = 0
        for mid, _, _, _ in MUTANTS:
            reasons = results[mid]
            state = "ÖLDÜ " if reasons else "YAŞIYOR"
            killed += bool(reasons)
            print(f"{mid}  {state}  {descriptions[mid]}")
            for r in reasons[:2]:
                print(f"               {r}")
        summary.append((set_name, killed))
        print(f"Mutation skoru: {killed}/{len(MUTANTS)}")

    print("\n=== Özet ===")
    for set_name, killed in summary:
        print(f"{set_name:8s} {killed:2d}/{len(MUTANTS)}  {SETS[set_name][0]}")


if __name__ == "__main__":
    main()
