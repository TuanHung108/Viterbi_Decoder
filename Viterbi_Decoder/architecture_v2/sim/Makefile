SHELL := /bin/bash
.DEFAULT_GOAL := all

# Chỉ cấp tên tự động cho những lệnh tạo kết quả mới.
ifeq ($(origin RUN),undefined)
ifneq ($(filter all xcelium questa test regression top units defaults wave waves,$(or $(MAKECMDGOALS),all)),)
RUN := run_$(shell date +%Y%m%d_%H%M%S)_$(shell printf '%s' $$$$)
endif
endif
ifeq ($(origin RUN),command line)
override RUN := $(value RUN)
endif
ifneq ($(filter clean,$(MAKECMDGOALS)),)
ifneq ($(origin RUN),override)
$(error Ghi rõ tên đợt cần xóa. Ví dụ make clean RUN=thu01 DRY_RUN=1)
endif
ifneq ($(words $(MAKECMDGOALS)),1)
$(error Chạy riêng lệnh clean)
endif
endif

TEST ?=
TESTS ?= TC03 TC04 TC05 TC06 TC07 TC08
DETAIL ?= 0
MODE ?= top_normal
WAVE ?= 0
DRY_RUN ?= 0
VLIB ?= vlib
VMAP ?= vmap
VLOG ?= vlog
VSIM ?= vsim
VCOVER ?= vcover
XRUN ?= xrun
SIMVISION ?= simvision
export TOOL RUN TEST TESTS WAVE DETAIL MODE DRY_RUN VLIB VMAP VLOG VSIM VCOVER XRUN SIMVISION
.PHONY: all xcelium questa summary test regression top units defaults coverage report viewcov html wave waves view clean help
group = $(if $(strip $(TEST)),test,all)

# Khi có bộ log Xcelium lưu từ trước, chỉ đọc log rồi chạy QuestaSim.
all:
	@if [[ -f "logs/$$RUN/xcelium/source_run.txt" ]]; then \
	    bash scripts/functional.sh "$$RUN"; \
	else \
	    bash scripts/run_xcelium.sh "$(group)" "$$RUN"; \
	fi
	@bash scripts/run_questa.sh "$(group)" "$$RUN"

xcelium:
	@bash scripts/run_xcelium.sh "$(group)" "$$RUN"

test regression top units defaults wave waves view:
	@bash scripts/run_xcelium.sh "$@" "$$RUN"

summary:
	@bash scripts/functional.sh "$$RUN"

questa:
	@bash scripts/run_questa.sh "$(group)" "$$RUN"

coverage report viewcov html:
	@bash scripts/coverage.sh "$@" "$$RUN" "$$MODE" "$$TEST"

clean:
	@bash scripts/clean.sh "$$RUN" "$$DRY_RUN"

help:
	@echo 'Đã có kết quả. Xem bằng make html RUN=round2 hoặc make view RUN=round1 TEST=TC03.'
	@echo 'Xcelium  |  Kết quả kiểm thử chức năng cho Vplan và báo cáo final'
	@echo 'make xcelium RUN=r01 DETAIL=1 WAVE=1       Chạy TC01–TC09, ghi log và SHM'
	@echo 'make xcelium RUN=thu1 TEST=TC01           Chạy một bài, mặc định không ghi SHM'
	@echo 'make summary RUN=round1                  Đọc lại log Xcelium, xuất TXT và CSV'
	@echo 'make wave RUN=w01 TEST=TC03               Ghi một SHM'
	@echo 'make waves RUN=w02 TESTS="TC03 TC04"      Ghi nhiều SHM, mặc định TC03–TC08'
	@echo 'make view RUN=round1 TEST=TC08           Mở SHM có sẵn bằng SimVision'
	@echo 'QuestaSim  |  Code coverage của DUT'
	@echo 'make questa RUN=r01                       Chạy TC01–TC09, gộp và xuất UCDB, TXT, HTML'
	@echo 'make questa RUN=thu1 TEST=TC01            Đo riêng một bài'
	@echo 'make coverage RUN=r01                     Gộp lại TC01–TC03 từ UCDB'
	@echo 'make coverage RUN=r01 MODE=with_defaults  Gộp lại TC01–TC03 và TC09'
	@echo 'make report RUN=r01 TEST=TC04             Xuất lại từ UCDB, bỏ TEST để đọc bản gộp'
	@echo 'make viewcov RUN=r01                      Mở UCDB bằng QuestaSim'
	@echo 'make html RUN=r01                         Mở báo cáo HTML'
	@echo 'Cả hai công cụ'
	@echo 'make all RUN=r02 DETAIL=1 WAVE=1           Chạy Xcelium rồi QuestaSim'
	@echo 'make clean RUN=r02 DRY_RUN=1              Xem trước, bỏ DRY_RUN=1 để xóa đợt này'
