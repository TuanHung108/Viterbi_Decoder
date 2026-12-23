#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
run=${1:-}
preview=${2:-0}
check_run "$run"
[[ "$run" != images ]] || fail "images là thư mục ảnh dùng chung."
[[ "$preview" == 0 || "$preview" == 1 ]] || fail "DRY_RUN phải bằng 0 hoặc 1."
lock_results -x

# TOOL=questa chỉ dọn kết quả đo coverage, giữ lại log chức năng và SHM.
case "${TOOL:-all}" in
    all) paths=("sim/logs/$run" "sim/waves/$run" "sim/work/$run" "cov_store/$run" "coverage_html/$run") ;;
    questa) paths=("sim/logs/$run/questa" "sim/work/$run/questa" "sim/work/$run/viewcov"
                   "cov_store/$run/top" "cov_store/$run/unit" "cov_store/$run/reports" "coverage_html/$run") ;;
    *) fail "TOOL phải là all hoặc questa." ;;
esac

for entry in "${paths[@]}"; do
    path="$ROOT"
    IFS=/ read -ra parts <<< "$entry"
    for part in "${parts[@]}"; do
        path="$path/$part"
        [[ ! -L "$path" ]] || fail "Từ chối đi qua liên kết tượng trưng $path."
        [[ ! -e "$path" || -d "$path" ]] || fail "Đường dẫn không phải thư mục $path."
    done
done
found=0
for entry in "${paths[@]}"; do
    path="$ROOT/$entry"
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
