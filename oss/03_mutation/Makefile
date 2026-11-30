# make                 üç property setinin hepsiyle mutation analizi (yaklaşık 30 saniye)
# make ctrl            tek bir set: ctrl, data_rtl ya da data
# make equiv M=M12     bir mutantın orijinale eşdeğer olup olmadığını tam ispatla
# make clean           koşu klasörünü (runs/) siler
PY   ?= python3 -I
SETS := ctrl data_rtl data

all: check-tools
	@$(PY) mutate.py

$(SETS): check-tools
	@$(PY) mutate.py $@

equiv: check-tools
	@test -n "$(M)" || { echo "kullanım: make equiv M=M12"; exit 1; }
	@$(PY) mutate.py --equiv $(M)

check-tools:
	@command -v sby >/dev/null || { echo "sby bulunamadı: önce 'source <oss-cad-suite>/environment' çalıştır"; exit 1; }

clean:
	rm -rf runs __pycache__

.PHONY: all equiv check-tools clean $(SETS)
