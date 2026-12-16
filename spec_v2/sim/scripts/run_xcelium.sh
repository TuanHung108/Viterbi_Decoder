#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
action=${1:-all}
run=${2:-}
check_run "$run"
lock_results -s
XRUN=${XRUN:-xrun}
SIMVISION=${SIMVISION:-simvision}
wave=${WAVE:-0}
waves="$SIM/wave/$run"
logs="$SIM/log/$run/xcelium"
base="$SIM/work/$run/xcelium"

case "$action" in
    view)
        tc=${TEST:-TC03}
        check_test "$tc"
        db="$waves/$tc.shm"
        [[ -d "$db" ]] || fail "Chưa có $db. Ghi bằng make wave RUN=moi TEST=$tc"
        need_tools "$SIMVISION"
        mkdir -p -- "$SIM/work/$run/simvision"
        cd -- "$SIM/work/$run/simvision"
        exec "$SIMVISION" "$db" ;;
    wave) tests=("${TEST:-TC03}"); wave=1 ;;
    waves)
        wave=1
        list=${TESTS:-TC03 TC04 TC05 TC06 TC07 TC08}
        [[ $list =~ [^[:space:]] ]] || fail "Danh sách TESTS rỗng."
        read -r -a tests <<< "$list" ;;
    *) select_tests "$action" ;;
esac

[[ $wave == 0 || $wave == 1 ]] || fail "WAVE phải bằng 0 hoặc 1."
need_tools "$XRUN" sha256sum
read_sources
seen=" "
for tc in "${tests[@]}"; do
    check_test "$tc"
    [[ $seen != *" $tc "* ]] || fail "Tên $tc bị lặp trong TESTS."
    seen+="$tc "
    if [[ -e "$waves/$tc.shm" || -e "$base/$tc" || -e "$logs/$tc.log" ]]; then
        fail "Xcelium đã chạy $tc với RUN=$run. Chọn RUN mới để giữ kết quả cũ."
    fi
done

mkdir -p -- "$base" "$logs"
if [[ $wave == 1 ]]; then mkdir -p -- "$waves"; fi
status=0
for tc in "${tests[@]}"; do
    test_args "$tc"
    work="$base/$tc"
    log="$logs/$tc.log"
    db="$waves/$tc.shm"
    mkdir -- "$work"
    source_hashes > "$logs/$tc.sha256"
    peer="$SIM/coverage/$run/$scope/$tc.sha256"
    if [[ -s "$peer" ]] && ! cmp -s "$logs/$tc.sha256" "$peer"; then
        fail "Nguồn $tc khác với lần chạy QuestaSim trong RUN=$run. Chọn RUN mới."
    fi

    # Xcelium chạy checker và ghi dạng sóng nếu được yêu cầu.
    cmd=(-64bit -sv -timescale 1ns/1ps -top "$top" -access +rwc
         "${includes[@]}" "${rtl[@]}" "${tb[@]}" "${args[@]}" -l "$work/xrun.log")
    if [[ $wave == 1 ]]; then
        export VITERBI_WAVE_DB="$db" VITERBI_TB_TOP="$top"
        cmd+=(-input "$SCRIPT/wave.tcl")
    fi

    echo "[Xcelium] $tc | RUN=$run | $top | WAVE=$wave" | tee "$log"
    if ! (cd -- "$work" && "$XRUN" "${cmd[@]}") 2>&1 | tee -a "$log"; then
        echo "[FAIL] $tc | RUN=$run | xrun dừng do lỗi. Xem $log" | tee -a "$log"
        status=1
        continue
    fi
    if ! (check_log "$tc" "$log"); then
        echo "[FAIL] $tc | RUN=$run | Thiếu xác nhận của checker hoặc có lỗi trong log." | tee -a "$log"
        status=1
        continue
    fi
    echo "[PASS] $tc | RUN=$run | Kiểm thử chức năng trên Xcelium." | tee -a "$log"
    if [[ $wave == 1 ]]; then
        for ext in dsn trn; do
            if ! find "$db" -type f -name "*.$ext" -size +0c -print -quit | grep -q .; then
                echo "[Lỗi SHM] $tc | Thiếu dữ liệu .$ext trong $db." | tee -a "$log"
                status=1
            fi
        done
    fi
done
bash "$SCRIPT/functional.sh" "$run" || status=1
exit "$status"
