# make                 üç property setinin hepsiyle mutation analizi
# make ctrl            tek bir set: ctrl, data_rtl ya da data
# make JG="jg"         Jasper'ı başlatan komut farklıysa
# make JOBS=2          paralel koşu sayısı (lisans sayına göre)
# make clean           koşu klasörünü (runs/) siler
PY   ?= python3 -I
JG   ?= jg
JOBS ?= 1
SETS := ctrl data_rtl data

all:
	@$(PY) mutate_jg.py --jg "$(JG)" -j $(JOBS)

$(SETS):
	@$(PY) mutate_jg.py --jg "$(JG)" -j $(JOBS) $@

clean:
	rm -rf runs

.PHONY: all clean $(SETS)
