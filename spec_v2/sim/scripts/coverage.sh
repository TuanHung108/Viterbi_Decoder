#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
action=${1:-}
run=${2:-}
mode=${3:-functional}
tc=${4:-}
IMC=${IMC:-imc}
check_run "$run"
lock_results -s
case "$action" in merge|report|imc) ;; *) fail "Lệnh coverage chưa hợp lệ.";; esac
case "$mode" in
    functional)    tests="TC01 TC02 TC03" ;;
    with_defaults) tests="TC01 TC02 TC03 TC09" ;;
    *) fail "MODE phải là functional hoặc with_defaults." ;;
esac
command -v "$IMC" >/dev/null || fail "Chưa tìm thấy IMC. Hãy nạp môi trường Cadence."
# Có thể đọc trực tiếp dữ liệu của một đợt cũ. Chỉ ghi TXT ở dự án hiện tại.
source_dir=${5:-}
if [[ -n "$source_dir" ]]; then
    [[ "$action" != merge ]] || fail "Chỉ dùng FROM khi xuất báo cáo hoặc mở IMC."
    source_dir=$(cd -- "$source_dir" && pwd -P) || fail "Không mở được thư mục FROM."
    [[ ! -d "$SIM/coverage/$run/top" && ! -d "$SIM/coverage/$run/unit" ]] ||
        fail "Hãy chọn RUN mới cho báo cáo đọc từ thư mục khác."
fi
base=$(cov_base "$run" "$tc" "$source_dir")
if [[ -n "$tc" ]]; then
    check_test "$tc"
    [[ "$mode" == functional && "$action" != merge ]] || fail "Khi chọn TEST, không gộp hoặc dùng MODE=with_defaults."
    name=$tc
    db="$base/scope/$tc"
else
    name=$mode
    db="$base/scope/merged_$mode"
fi
out="$SIM/coverage/$run/reports/$name"
log="$SIM/log/$run"
export VIT_DB="$db" VIT_ACTION="$action" VIT_OUT="$out" VIT_INPUTS=""

if [[ "$action" == merge ]]; then
    for t in $tests; do
        transcript="$log/$t.log"
        [[ -s "$transcript" ]] && grep -aFq "[PASS] $t | RUN=$run |" "$transcript" ||
            fail "Chưa có kết quả PASS của $t trong RUN=$run. Xem $transcript."
        has_ucd "$base/scope/$t" || fail "Thiếu dữ liệu coverage của $t."
    done
    if [[ -e "$db" ]]; then
        fail "Đã có $db. Dùng make report RUN=$run MODE=$mode để xuất lại TXT."
    fi
    export VIT_INPUTS="$tests"
    echo "[IMC] Gộp $tests | RUN=$run | MODE=$mode"
else
    has_ucd "$db" || fail "Không tìm thấy dữ liệu UCD tại $db. Kiểm tra RUN, TEST và MODE."
fi

mkdir -p -- "$log" "$SIM/work/$run/imc_$name"
cd -- "$SIM/work/$run/imc_$name"
if [[ "$action" == imc ]]; then
    echo "[IMC] Mở $db"
    exec "$IMC" -gui -init "$SCRIPT/coverage.tcl"
fi

# Chỉ công bố báo cáo khi cả hai file mới đã được IMC ghi đầy đủ.
mkdir -p -- "$out"
tmp=$(mktemp -d "$out/.tmp.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
export VIT_OUT="$tmp"
if ! "$IMC" -exec "$SCRIPT/coverage.tcl" 2>&1 | tee "$log/imc_$name.log"; then
    fail "IMC gặp lỗi. Xem $log/imc_$name.log."
fi
grep -aFq '[IMC] Đã ghi đủ hai báo cáo.' "$log/imc_$name.log" || fail "IMC chưa xác nhận xuất xong báo cáo."
has_ucd "$db" || fail "Chưa tìm thấy dữ liệu coverage sau khi gộp."
for f in summary.txt detail.txt; do
    [[ -f "$tmp/$f" && -s "$tmp/$f" ]] || fail "IMC chưa ghi $f."
done
mv -f -- "$tmp/summary.txt" "$tmp/detail.txt" "$out/"
echo "[Tổng hợp] $out/summary.txt"
echo "[Chi tiết] $out/detail.txt"
