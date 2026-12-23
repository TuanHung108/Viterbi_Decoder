#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
action=${1:-test}
run=${2:-}
check_run "$run"
VLIB=${VLIB:-vlib}
VMAP=${VMAP:-vmap}
VLOG=${VLOG:-vlog}
VSIM=${VSIM:-vsim}
VCOVER=${VCOVER:-vcover}
need_tools "$VLIB" "$VMAP" "$VLOG" "$VSIM" "$VCOVER" sha256sum
read_sources
lock_results -s

select_tests "$action"

logs="$SIM/logs/$run/questa"
cov="$STORE/$run"
base="$SIM/work/$run/questa"
mkdir -p -- "$logs" "$cov" "$base"
for tc in "${tests[@]}"; do
    set_test "$tc"
    if [[ -e "$base/$tc" || -e "$logs/$tc.log" || -e "$cov/$scope/$tc.ucdb" ]]; then
        fail "$tc đã có trong RUN=$run. Dùng tên RUN mới để giữ kết quả trước."
    fi
done

# Tạo thư viện work riêng cho từng testcase để chạy độc lập.
simulate() (
    set -e
    cd -- "$work" || exit 1
    echo "[QuestaSim] $tc | RUN=$run | DUT=/$top/dut | +cover=$CODES"
    "$VLIB" work || exit 1
    "$VMAP" -c || exit 1
    ini="$work/modelsim.ini"
    "$VMAP" -modelsimini "$ini" work "$work/work" || exit 1

    # Chỉ biên dịch RTL với coverage. Các file include của TB do trình biên dịch đọc.
    "$VLOG" -modelsimini "$ini" -work work -timescale 1ns/1ps "+cover=$CODES" "${rtl[@]}" || exit 1
    "$VLOG" -modelsimini "$ini" -work work -sv "${includes[@]}" "${tb[@]}" || exit 1

    export VIT_DUT="/$top/dut" VIT_CODES="$CODES" VIT_TC="$tc"
    cp -- "$SCRIPT/simulate.do" simulate.do || exit 1
    "$VSIM" -modelsimini "$ini" -c -t 1ps -coverage -voptargs=+acc -onfinish exit \
        "work.$top" "${args[@]}" -do 'do simulate.do'
)

for tc in "${tests[@]}"; do
    test_args "$tc"
    work="$base/$tc"
    log="$logs/$tc.log"
    db="$cov/$scope/$tc.ucdb"
    mkdir -- "$work"
    mkdir -p -- "$cov/$scope"

    # Lưu mã kiểm tra để tránh gộp kết quả từ hai phiên bản khác nhau.
    source_hashes > "$work/inputs.sha256"
    peer="$SIM/logs/$run/xcelium/$tc.sha256"
    if [[ -s "$peer" ]] && ! cmp -s "$work/inputs.sha256" "$peer"; then
        fail "Nguồn $tc khác với lần chạy Xcelium trong RUN=$run. Chọn RUN mới."
    fi
    if ! simulate 2>&1 | tee "$log"; then
        echo "[FAIL] $tc | RUN=$run | QuestaSim dừng do lỗi. Xem $log" | tee -a "$log"
        exit 1
    fi
    check_log "$tc" "$log"
    [[ -s "$work/result.ucdb" ]] || fail "Không có UCDB cho $tc. Kiểm tra license coverage và $log."
    mv -- "$work/result.ucdb" "$db"
    cp -- "$work/inputs.sha256" "$cov/$scope/$tc.sha256"
    echo "[UCDB] $tc | RUN=$run | QuestaSim đã lưu $db" | tee -a "$log"
done

# Xuất sau khi chạy xong cả nhóm. Nếu vcover lỗi vẫn giữ nguyên các UCDB đã tạo.
status=0
for tc in "${tests[@]}"; do
    bash "$SCRIPT/coverage.sh" report "$run" top_normal "$tc" || status=1
done
if [[ $action == all ]]; then
    for mode in top_normal with_defaults; do
        bash "$SCRIPT/coverage.sh" coverage "$run" "$mode" || status=1
    done
fi
(( status == 0 )) || fail "Còn lỗi xuất báo cáo. Xem log trong $logs và chạy lại make report hoặc make coverage."
echo "[Hoàn tất] RUN=$run | ${tests[*]} | Báo cáo trong $cov/reports và $HTML_ROOT/$run"
