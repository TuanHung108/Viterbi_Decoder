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

# Các bài của Top được include trong tb_top. Mỗi khối còn lại có testbench riêng.
case "$TEST" in
    TC01|TC02|TC03|TC09) top=tb_top; dut=viterbi_top; entry=tb_top.sv ;;
    TC04) top=tb_controller; dut=viterbi_controller; entry=test_case/TC04_controller.sv ;;
    TC05) top=tb_frame_bank; dut=frame_survivor_bank; entry=test_case/TC05_frame_bank.sv ;;
    TC06) top=tb_metric_bank; dut=path_metric_bank; entry=test_case/TC06_metric_bank.sv ;;
    TC07) top=tb_acs; dut=add_compare_select_unit; entry=test_case/TC07_acs.sv ;;
    TC08) top=tb_traceback; dut=traceback_unit; entry=test_case/TC08_traceback.sv ;;
esac
work="$SIM/work/$RUN/$TEST"
log="$SIM/log/$RUN/$TEST.log"
cov=$(cov_base "$RUN" "$TEST")
shm="$SIM/wave/$RUN/$TEST.shm"
if [[ -e "$work" || -e "$log" || -e "$shm" || -e "$cov/scope/$TEST" ]]; then
    fail "Đã có $TEST trong RUN=$RUN. Chọn RUN khác hoặc bỏ RUN để tự đặt tên mới."
fi
mkdir -p -- "$SIM/log/$RUN" "$SIM/work/$RUN" "$cov"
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
      "+incdir+$ROOT/tb" "+incdir+$ROOT/tb/test_case")
[[ -r "$ROOT/rtl/files.f" ]] || failed "Thiếu danh sách rtl/files.f."
while IFS= read -r f || [[ -n "$f" ]]; do
    f=${f%$'\r'}
    [[ -n "$f" ]] || continue
    [[ -r "$ROOT/rtl/$f" ]] || failed "Không đọc được rtl/$f."
    args+=("$ROOT/rtl/$f")
done < "$ROOT/rtl/files.f"
args+=("$ROOT/tb/viterbi_tb_if.sv" "$ROOT/tb/$entry" "+TEST=$TEST"
       "+DATA_DIR=$ROOT/data" "+WAVE_DIR=$ROOT/data/spec_waveform")
if [[ "$DETAIL" == 1 ]]; then args+=(+CHI_TIET); fi
if [[ "$WAVE" == 1 ]]; then
    mkdir -p -- "$SIM/wave/$RUN"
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
has_ucd "$cov/scope/$TEST" || failed "Không có dữ liệu coverage UCD tại $cov/scope/$TEST."
say "[Coverage] $cov/scope/$TEST"

# Xuất báo cáo là bước riêng. Nếu IMC gặp lỗi, có thể xuất lại mà không chạy lại DUT.
if [[ "$TXT" == 1 ]]; then
    if command -v "${IMC:-imc}" >/dev/null; then
        if ! bash "$SCRIPT/coverage.sh" report "$RUN" functional "$TEST" 2>&1 | tee -a "$log"; then
            say "[Cảnh báo] Chưa xuất được TXT. Chạy lại make report RUN=$RUN TEST=$TEST"
        fi
    else
        say "[Cảnh báo] Chưa có IMC. Sau khi nạp IMC, chạy make report RUN=$RUN TEST=$TEST"
    fi
fi
say "[Nhật ký] $log"
say "[PASS] $TEST | RUN=$RUN | Đã kiểm tra DUT và có dữ liệu coverage."
