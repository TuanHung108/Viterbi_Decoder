#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
run=${1:-}
preview=${2:-0}
check_run "$run"
[[ "$preview" == 0 || "$preview" == 1 ]] || fail "DRY_RUN phải bằng 0 hoặc 1."
lock_results -x

# Kiểm tra cả bốn đường dẫn trước khi xóa bất cứ thư mục nào.
for dir in log wave work coverage; do
    path="$SIM/$dir/$run"
    [[ ! -L "$SIM/$dir" && ! -L "$path" ]] || fail "Từ chối đi qua liên kết tượng trưng $path."
    [[ ! -e "$path" || -d "$path" ]] || fail "Đường dẫn không phải thư mục $path."
done
found=0
for dir in log wave work coverage; do
    path="$SIM/$dir/$run"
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
