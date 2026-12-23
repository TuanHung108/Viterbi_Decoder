#!/usr/bin/env bash
# Các script dùng chung danh sách file và ánh xạ testcase sang testbench.
SIM=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
ROOT=$(dirname -- "$SIM")
SCRIPT="$SIM/scripts"
CODES=bcefs
STORE="$ROOT/cov_store"
HTML_ROOT="$ROOT/coverage_html"

fail() {
    printf '[LỖI] %s\n' "$*" >&2
    exit 2
}

need_tools() {
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null 2>&1 || fail "Thiếu lệnh $cmd. Kiểm tra môi trường công cụ hoặc PATH."
    done
}

check_run() {
    local LC_ALL=C
    [[ ${1:-} =~ ^[A-Za-z0-9_-]+$ ]] || fail 'Ghi RUN gồm chữ không dấu, số, gạch dưới hoặc gạch ngang.'
}

check_test() {
    [[ ${1:-} =~ ^TC0[1-9]$ ]] || fail "Tên testcase phải từ TC01 đến TC09."
}

# Không dọn thư mục khi vẫn có tiến trình đang dùng kết quả.
lock_results() {
    need_tools flock
    exec 9< "$SIM"
    flock -n "$1" 9 || fail "Thư mục đang được sử dụng. Hãy thử lại khi tiến trình khác đã xong."
}

set_test() {
    check_test "$1"
    case "$1" in
        TC01|TC02|TC03|TC09) top=tb_top; entry=tb_top/tb_top.sv; scope=top ;;
        TC04) top=tb_controller; entry=tests/TC04_controller.sv; scope=unit ;;
        TC05) top=tb_frame_bank; entry=tests/TC05_frame_bank.sv; scope=unit ;;
        TC06) top=tb_metric_bank; entry=tests/TC06_metric_bank.sv; scope=unit ;;
        TC07) top=tb_acs; entry=tests/TC07_acs.sv; scope=unit ;;
        TC08) top=tb_traceback; entry=tests/TC08_traceback.sv; scope=unit ;;
    esac
}

read_sources() {
    local f
    [[ ${DETAIL:-0} == 0 || ${DETAIL:-0} == 1 ]] || fail "DETAIL phải bằng 0 hoặc 1."
    [[ -r "$ROOT/rtl/files.f" ]] || fail "Thiếu rtl/files.f."
    rtl=()
    while IFS= read -r f || [[ -n "$f" ]]; do
        f=${f%$'\r'}
        [[ -n "$f" ]] || continue
        [[ -s "$ROOT/rtl/$f" ]] || fail "Thiếu file RTL $f."
        rtl+=("$ROOT/rtl/$f")
    done < "$ROOT/rtl/files.f"
    [[ ${#rtl[@]} -gt 0 ]] || fail "Danh sách RTL rỗng."
    includes=("+incdir+$ROOT/tb/tb_top" "+incdir+$ROOT/tb/tests")
}

test_args() {
    set_test "$1"
    tb=("$ROOT/tb/tb_top/viterbi_tb_if.sv" "$ROOT/tb/$entry")
    args=("+TEST=$1" "+DATA_DIR=$ROOT/data" "+WAVE_DIR=$ROOT/data/spec_waveform")
    if [[ ${DETAIL:-0} == 1 ]]; then args+=(+CHI_TIET); fi
}

# Cả hai công cụ phải kết thúc ở đúng dòng tổng kết do checker phát ra.
check_log() {
    local tc=$1 log=$2
    if grep -aEq '\[FAIL\]|\*\* (Fatal|Error):|^.*: \*[EF],' "$log"; then
        fail "$tc có lỗi. Xem $log"
    fi
    grep -aEq "^[#[:space:]]*\\[DUT\\] +$tc +[|] +[1-9][0-9]* " "$log" ||
        fail "$tc chưa in tổng kết kiểm tra. Xem $log"
    if [[ $tc =~ ^TC0[3-8]$ ]]; then
        grep -aFq '41/41' "$log" || fail "$tc chưa đối chiếu đủ 41 mốc."
    fi
}

# Cùng một tên testcase sẽ chọn cùng bộ nguồn trên hai công cụ.
select_tests() {
    case "$1" in
        test)       tests=("${TEST:-TC01}") ;;
        top)        tests=(TC01 TC02 TC03) ;;
        units)      tests=(TC04 TC05 TC06 TC07 TC08) ;;
        regression) tests=(TC01 TC02 TC03 TC04 TC05 TC06 TC07 TC08) ;;
        defaults)   tests=(TC09) ;;
        all)        tests=(TC01 TC02 TC03 TC04 TC05 TC06 TC07 TC08 TC09) ;;
        *)          fail "Nhóm testcase không hợp lệ." ;;
    esac
}

# So sánh phiên bản RTL, testbench và dữ liệu giữa hai công cụ.
source_hashes() (
    cd -- "$ROOT" || exit 1
    sha256sum rtl/files.f rtl/*.v tb/tb_top/*.sv tb/tests/*.sv \
        data/input.txt data/output.txt data/spec_waveform/*.txt
)
