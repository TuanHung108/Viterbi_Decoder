#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
run=${1:-}
preview=${2:-0}
check_run "$run"
[[ "$preview" == 0 || "$preview" == 1 ]] || fail "DRY_RUN phải bằng 0 hoặc 1."
lock_results -x

# TOOL=questa chỉ dọn kết quả đo coverage, giữ lại log chức năng và SHM.
case "${TOOL:-all}" in
    all) paths=("log/$run" "wave/$run" "work/$run" "coverage/$run") ;;
    questa) paths=("log/$run/questa" "work/$run/questa" "work/$run/viewcov" "coverage/$run") ;;
    *) fail "TOOL phải là all hoặc questa." ;;
esac

# Kiểm tra mọi đường dẫn trước khi bắt đầu xóa.
for entry in "${paths[@]}"; do
    dir=${entry%%/*}
    path="$SIM/$entry"
    [[ ! -L "$SIM/$dir" && ! -L "$SIM/$dir/$run" && ! -L "$path" ]] || fail "Từ chối đi qua liên kết tượng trưng $path."
    [[ ! -e "$path" || -d "$path" ]] || fail "Đường dẫn không phải thư mục $path."
done
found=0
for entry in "${paths[@]}"; do
    dir=${entry%%/*}
    path="$SIM/$entry"
    [[ -d "$path" ]] || continue
    found=1
    if [[ "$preview" == 1 ]]; then
        echo "[Sẽ xóa] $path"
    else
        rm -r -- "$path"
        echo "[Đã xóa] $path"
    fi
done
if [[ "$found" == 0 ]]; then echo "Không có kết quả nào với RUN=$run."; fi
