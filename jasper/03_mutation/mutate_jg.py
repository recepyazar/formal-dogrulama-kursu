#!/usr/bin/env python3
"""Ders 3 (JasperGold): fifo.sv üzerinde mutation testing.

Mutant listesi ../../oss/03_mutation/mutate.py ile ortaktır; iki kol aynı mutantları dener.
Her mutant için ayrı bir klasörde bir Jasper koşusu yapılır. Koşu sonunda Tcl, her property'nin
durumunu results.txt dosyasına yazar. Bir mutant şu durumlarda "öldürülmüş" sayılır:
  - bir assertion "cex" verirse, ya da
  - bir cover "unreachable" olursa.

Kullanım:
  python3 mutate_jg.py                  # üç property setinin hepsi
  python3 mutate_jg.py ctrl data        # sadece seçilen setler
  python3 mutate_jg.py --jg "jg"        # Jasper'ı başlatan komut (varsayılan: jg)
  python3 mutate_jg.py -j 2             # paralel koşu sayısı (lisans sayına göre; varsayılan 1)
"""
import argparse
import concurrent.futures as cf
import importlib.util
import pathlib
import shlex
import shutil
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
RUNS = HERE / "runs"

# Ortak mutant listesini açık kaynak dersten yükle.
_spec = importlib.util.spec_from_file_location("oss_mutate", HERE.parent.parent / "oss" / "03_mutation" / "mutate.py")
_oss = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_oss)
MUTANTS = _oss.MUTANTS
mutate = _oss.mutate

PROPS = ["fifo_ctrl_props.sv", "fifo_data_props.sv", "bind_data.sv", "bind_data_rtl.sv"]
SETS = {
    "ctrl":     ("Kontrol property'leri + cover'lar",
                 ["fifo_ctrl_props.sv"], []),
    "data_rtl": ("+ veri bütünlüğü, checker RTL'in iç sinyallerinden besleniyor",
                 ["fifo_ctrl_props.sv", "fifo_data_props.sv", "bind_data_rtl.sv"], ["u_fifo_data_props.f_pick"]),
    "data":     ("+ veri bütünlüğü, checker port'lardan (spec'ten) besleniyor",
                 ["fifo_ctrl_props.sv", "fifo_data_props.sv", "bind_data.sv"], ["u_fifo_data_props.f_pick"]),
}

TCL = """clear -all
analyze -sv12 {files}
elaborate -top fifo
clock clk
reset rst
{stopat}
prove -all
set fh [open results.txt w]
foreach p [get_property_list] {{
    puts $fh "$p [get_status $p]"
}}
close $fh
exit
"""


def run_one(jg_cmd, set_name, mid, source):
    _, files, stopat = SETS[set_name]
    d = RUNS / set_name / mid
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    (d / "fifo.sv").write_text(source)
    for f in files:
        shutil.copy(HERE / f, d / f)
    (d / "run.tcl").write_text(TCL.format(
        files=" ".join(["fifo.sv"] + files),
        stopat="\n".join(f"stopat {s}" for s in stopat)))
    with open(d / "jg.log", "w") as log:
        subprocess.run(shlex.split(jg_cmd) + ["-batch", "run.tcl"], cwd=d, stdout=log, stderr=subprocess.STDOUT)

    results = d / "results.txt"
    if not results.exists():
        return mid, None, [f"results.txt oluşmadı, {d.relative_to(HERE)}/jg.log dosyasına bak"]
    reasons = []
    for line in results.read_text().splitlines():
        parts = line.split()
        if len(parts) < 2:
            continue
        name, status = parts[0], " ".join(parts[1:]).lower()
        if "cex" in status:
            reasons.append(f"cex: {name}")
        elif "unreachable" in status:
            reasons.append(f"unreachable: {name}")
    return mid, reasons, []


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("sets", nargs="*", help="ctrl, data_rtl, data (varsayılan: hepsi)")
    ap.add_argument("--jg", default="jg", help="Jasper'ı başlatan komut (varsayılan: jg)")
    ap.add_argument("-j", "--jobs", type=int, default=1, help="paralel koşu sayısı (lisans sayına göre)")
    args = ap.parse_args()
    args.sets = args.sets or list(SETS)
    unknown = [s for s in args.sets if s not in SETS]
    if unknown:
        ap.error(f"bilinmeyen set: {', '.join(unknown)} (seçenekler: {', '.join(SETS)})")
    if shutil.which(shlex.split(args.jg)[0]) is None:
        sys.exit(f"'{args.jg}' bulunamadı: Jasper'ı yükle (örneğin 'module load jasper') ya da --jg ile yolunu ver")

    original = (HERE / "fifo.sv").read_text()
    descriptions = {mid: desc for mid, desc, _, _ in MUTANTS}
    summary = []
    for set_name in args.sets:
        print(f"\n=== {set_name}: {SETS[set_name][0]} ===")
        _, base, errors = run_one(args.jg, set_name, "orijinal", original)
        if errors:
            sys.exit("Hatasız tasarım çalıştırılamadı: " + errors[0])
        if base:
            sys.exit("Hatasız tasarım bu property setinde geçmiyor, önce onu düzelt:\n  " + "\n  ".join(base))

        with cf.ThreadPoolExecutor(args.jobs) as pool:
            futures = [pool.submit(run_one, args.jg, set_name, mid, mutate(original, old, new))
                       for mid, _, old, new in MUTANTS]
            results = {mid: (reasons, errors) for mid, reasons, errors in (f.result() for f in futures)}

        killed = 0
        for mid, _, _, _ in MUTANTS:
            reasons, errors = results[mid]
            if errors:
                print(f"{mid}  HATA     {descriptions[mid]}\n               {errors[0]}")
                continue
            killed += bool(reasons)
            print(f"{mid}  {'ÖLDÜ   ' if reasons else 'YAŞIYOR'}  {descriptions[mid]}")
            for r in reasons[:2]:
                print(f"               {r}")
        summary.append((set_name, killed))
        print(f"Mutation skoru: {killed}/{len(MUTANTS)}")

    print("\n=== Özet ===")
    for set_name, killed in summary:
        print(f"{set_name:8s} {killed:2d}/{len(MUTANTS)}  {SETS[set_name][0]}")


if __name__ == "__main__":
    main()
