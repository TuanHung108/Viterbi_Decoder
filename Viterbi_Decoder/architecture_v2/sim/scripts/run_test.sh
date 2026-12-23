#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
RUN=${1:-}
TEST=${2:-}
WAVE=${3:-0}
DETAIL=${DETAIL:-0}
TXT=${TXT:-1}
XRUN=${XRUN:-xrun}
check_run "$RUN"
check_test "$TEST"
[[ "$WAVE" =~ ^[01]$ && "$DETAIL" =~ ^[01]$ && "$TXT" =~ ^[01]$ ]] ||
    fail "WAVE, DETAIL và TXT chỉ nhận giá trị 0 hoặc 1."
lock_results -s

read_sources
test_args "$TEST"
case "$TEST" in
    TC01|TC02|TC03|TC09) dut=viterbi_top ;;
    TC04) dut=viterbi_controller ;;
    TC05) dut=frame_survivor_bank ;;
    TC06) dut=path_metric_bank ;;
    TC07) dut=add_compare_select_unit ;;
    TC08) dut=traceback_unit ;;
esac
work="$SIM/work/$RUN/xcelium/$TEST"
log="$SIM/logs/$RUN/xcelium/$TEST.log"
store="$STORE/$RUN/xcelium"
cov="$store/$scope"
if [[ $scope == unit ]]; then cov="$cov/$TEST"; fi
shm="$SIM/waves/$RUN/$TEST.shm"
if [[ -e "$work" || -e "$log" || -e "$shm" || -e "$cov/scope/$TEST" ]]; then
    fail "Đã có $TEST trong RUN=$RUN. Chọn RUN khác hoặc bỏ RUN để tự đặt tên mới."
fi
mkdir -p -- "$(dirname -- "$log")" "$(dirname -- "$work")" "$cov"
mkdir -- "$work"
cd -- "$work"

# Ghi cả thông báo của script, đầu ra chuẩn và lỗi của xrun vào cùng một bản ghi.
say() { printf '%s\n' "$*" | tee -a "$log"; }
failed() { say "[FAIL] $TEST | RUN=$RUN | $*"; exit 1; }
say "[Bắt đầu] $TEST | RUN=$RUN | DUT=$dut | WAVE=$WAVE | DETAIL=$DETAIL"
say "[Thư mục] $work"
command -v "$XRUN" >/dev/null || failed "Chưa tìm thấy xrun. Hãy nạp môi trường Xcelium."

# Mảng tham số luôn có phần tử, kể cả khi tắt ghi dạng sóng.
args=(-64bit -sv -timescale 1ns/1ps -top "$top" -access +rwc
      -coverage b:e:f -covdut "$dut" -covfile "$SCRIPT/coverage.ccf"
      -covworkdir "$cov" -covscope scope -covtest "$TEST"
      "${includes[@]}" "${rtl[@]}" "${tb[@]}" "${args[@]}")
if [[ "$WAVE" == 1 ]]; then
    mkdir -p -- "$SIM/waves/$RUN"
    export VITERBI_WAVE_DB="$shm" VITERBI_TB_TOP="$top"
    args+=(-input "$SCRIPT/wave.tcl")
fi

if "$XRUN" "${args[@]}" -l "$work/xrun.log" 2>&1 | tee -a "$log"; then
    say "[Xcelium] Đã kết thúc mô phỏng."
else
    codes=("${PIPESTATUS[@]}")
    failed "Mã thoát xrun=${codes[0]}, tee=${codes[1]}. Xem thông báo phía trên."
fi

# Đọc lại bản ghi sau khi tee đã đóng file. Không dùng file trạng thái riêng.
grep -aEq "^\[DUT\] $TEST [|] [1-9][0-9]* " "$log" ||
    failed "Testbench chưa xác nhận hoàn thành các phép kiểm tra."
if [[ "$TEST" =~ ^TC0[3-8]$ ]]; then
    grep -aFq '[Định thời] Khớp 41/41' "$log" || failed "Chưa đối chiếu đủ 41 mốc."
fi
if [[ "$WAVE" == 1 ]]; then
    [[ -e "$shm" ]] || failed "Không có dữ liệu dạng sóng $shm."
    say "[Dạng sóng] $shm"
fi
find "$cov/scope/$TEST" -type f -name "*.ucd" -size +0c -print -quit | grep -q . || failed "Không có dữ liệu coverage UCD tại $cov/scope/$TEST."
say "[Coverage] $cov/scope/$TEST"

# Xuất báo cáo là bước riêng. Nếu IMC gặp lỗi, có thể xuất lại mà không chạy lại DUT.
if [[ "$TXT" == 1 ]]; then
    export VIT_DB="$cov/scope/$TEST" VIT_ACTION=report VIT_OUT="$store/reports/$TEST"
    mkdir -p -- "$VIT_OUT"
    if ! "${IMC:-imc}" -batch -exec "$SCRIPT/coverage.tcl" 2>&1 | tee -a "$log"; then
        say "[Cảnh báo] Chưa xuất được TXT bằng IMC. Đã giữ dữ liệu tại $VIT_DB."
    fi
fi
say "[Nhật ký] $log"
say "[PASS] $TEST | RUN=$RUN | Đã kiểm tra DUT và có dữ liệu coverage."
