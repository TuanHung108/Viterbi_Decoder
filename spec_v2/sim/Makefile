SHELL := /bin/bash
.DEFAULT_GOAL := all

# Chỉ tự đặt tên khi bắt đầu mô phỏng. Đọc và xóa kết quả luôn cần RUN cụ thể.
ifeq ($(origin RUN),undefined)
ifneq ($(filter test wave defaults top units regression all,$(or $(MAKECMDGOALS),all)),)
RUN := run_$(shell date +%Y%m%d_%H%M%S)_$(shell printf '%s' $$$$)
endif
endif
ifeq ($(origin RUN),command line)
override RUN := $(value RUN)
endif
ifneq ($(filter clean,$(MAKECMDGOALS)),)
ifneq ($(origin RUN),override)
$(error Hãy ghi rõ tên cần xóa, ví dụ make clean RUN=round1)
endif
ifneq ($(words $(MAKECMDGOALS)),1)
$(error Chạy riêng lệnh clean để không xóa dữ liệu đang sử dụng)
endif
endif

TEST ?=
WAVE ?= 0
DETAIL ?= 0
TXT ?= 1
MODE ?= functional
XRUN ?= xrun
IMC ?= imc
SIMVISION ?= simvision
DRY_RUN ?= 0
FROM ?=
export RUN TEST WAVE DETAIL TXT MODE XRUN IMC SIMVISION DRY_RUN FROM
.PHONY: help test wave view regression top units all defaults coverage report imc clean

test:
	@bash scripts/run_test.sh "$$RUN" "$${TEST:-TC01}" "$$WAVE"

wave:
	@bash scripts/run_test.sh "$$RUN" "$${TEST:-TC01}" 1

defaults:
	@bash scripts/run_test.sh "$$RUN" TC09 "$$WAVE"

# TC03 đến TC08 cần quan sát dạng sóng của từng khối.
top units regression:
	@set -e; case "$@" in \
	    top) tests="TC01 TC02 TC03";; \
	    units) tests="TC04 TC05 TC06 TC07 TC08";; \
	    regression) tests="TC01 TC02 TC03 TC04 TC05 TC06 TC07 TC08";; \
	esac; \
	for tc in $$tests; do \
	    w="$$WAVE"; case $$tc in TC0[3-8]) w=1;; esac; \
	    bash scripts/run_test.sh "$$RUN" "$$tc" "$$w"; \
	done; \
	echo "[Hoàn tất] RUN=$$RUN | Đã chạy $$tests"

all: regression
	@bash scripts/coverage.sh merge "$$RUN" functional

coverage:
	@bash scripts/coverage.sh merge "$$RUN" "$$MODE"

report imc:
	@bash scripts/coverage.sh "$@" "$$RUN" "$$MODE" "$$TEST" "$$FROM"

view:
	@set -eu; source scripts/common.sh; check_run "$$RUN"; \
	tc="$${TEST:-TC01}"; check_test "$$tc"; db="$$SIM/wave/$$RUN/$$tc.shm"; \
	[[ -e "$$db" ]] || fail "Không tìm thấy $$db. Hãy dùng make wave với RUN mới."; \
	lock_results -s; command -v "$$SIMVISION" >/dev/null || fail "Chưa nạp SimVision."; \
	"$$SIMVISION" "$$db"

clean:
	@bash scripts/clean.sh "$$RUN" "$$DRY_RUN"

help:
	@echo 'Chạy từ sim/. Xem thêm README.md trong thư mục này.'
	@echo 'make test TEST=TC01 RUN=thu1          Chạy một bài, có thể bỏ RUN để tự đặt tên'
	@echo 'make wave TEST=TC04 RUN=vi_du        Chạy một bài và ghi dạng sóng SHM'
	@echo 'make view TEST=TC04 RUN=vi_du        Mở dạng sóng đã lưu bằng SimVision'
	@echo 'make top RUN=nhom1                   Chạy TC01 đến TC03'
	@echo 'make units RUN=nhom1                 Chạy TC04 đến TC08'
	@echo 'make regression RUN=thu2             Chạy TC01 đến TC08, chưa gộp coverage'
	@echo 'make all RUN=round1                  Chạy TC01 đến TC08 và gộp TC01 đến TC03'
	@echo 'make coverage RUN=round1             Gộp coverage của Top và xuất TXT'
	@echo 'make defaults RUN=round1             Chạy riêng TC09 có ép tín hiệu'
	@echo 'make coverage RUN=round1 MODE=with_defaults   Gộp thêm TC09 vào báo cáo riêng'
	@echo 'make report RUN=round1 TEST=TC01     Xuất TXT từ dữ liệu đã có, bỏ TEST để đọc bản gộp'
	@echo 'make report RUN=cu TEST=TC01 FROM=/duong/dan/coverage/round1   Đọc đợt cũ tại chỗ'
	@echo 'make imc RUN=round1                  Mở bản gộp trong IMC, thêm TEST để mở một bài'
	@echo 'make clean RUN=thu1 DRY_RUN=1        Liệt kê các thư mục sẽ bị xóa'
	@echo 'make clean RUN=thu1                  Xóa log, wave, work và coverage của đúng tên này'
	@echo 'Tùy chọn khi chạy bài riêng: WAVE=1 ghi SHM, DETAIL=1 in chi tiết, TXT=0 bỏ xuất TXT từng bài.'
