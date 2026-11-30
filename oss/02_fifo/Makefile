# make         fifo.sby'deki bütün koşuları çalıştırır ve bir sonuç tablosu basar
# make <koşu>  tek bir koşuyu (ctrl_noh, ctrl, data_noh, data, pdr, bmc, reach, bug) çalıştırır ve özetini basar
# make clean   koşu klasörlerini siler
SBY   ?= sby
TASKS := ctrl_noh ctrl data_noh data pdr bmc reach bug

all: check-tools
	@$(SBY) -f fifo.sby >/dev/null 2>&1 || true
	@echo "KOŞU     SONUÇ"
	@for t in $(TASKS); do printf "%-8s %s\n" $$t "$$(cut -d' ' -f1 fifo_$$t/status 2>/dev/null || echo HATA)"; done

$(TASKS): check-tools
	@$(SBY) -f fifo.sby $@ >/dev/null 2>&1 || true
	@printf "%-8s %s\n" $@ "$$(cut -d' ' -f1 fifo_$@/status 2>/dev/null || echo HATA)"
	@grep -E 'summary: +(failed assertion|reached cover|unreached cover|  fifo)' fifo_$@/logfile.txt | sed 's/^SBY [0-9:]* //' || true

check-tools:
	@command -v $(SBY) >/dev/null || { echo "sby bulunamadı: önce 'source <oss-cad-suite>/environment' çalıştır"; exit 1; }

clean:
	rm -rf $(addprefix fifo_,$(TASKS)) fifo

.PHONY: all clean check-tools $(TASKS)
