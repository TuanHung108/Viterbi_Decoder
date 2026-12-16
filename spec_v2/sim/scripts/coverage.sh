#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
action=${1:-}
run=${2:-}
mode=${3:-top_normal}
tc=${4:-}
VCOVER=${VCOVER:-vcover}
check_run "$run"
lock_results -s
base="$SIM/coverage/$run"
case "$mode" in
    top_normal|functional) mode=top_normal; tests=(TC01 TC02 TC03) ;;
    with_defaults) tests=(TC01 TC02 TC03 TC09) ;;
    *) fail "MODE phải là top_normal hoặc with_defaults." ;;
esac
if [[ -n $tc ]]; then
    [[ $action != coverage ]] || fail "Gộp theo MODE, không đặt TEST. Dùng make report cho từng bài."
    set_test "$tc"
    name="$tc"
else
    scope=top
    name="$mode"
fi

db="$base/$scope/$name.ucdb"
reports="$base/reports"
out="$reports/$name"
logs="$SIM/log/$run/questa"
case "$action" in
    viewcov)
        [[ -s "$db" ]] || fail "Chưa có $db"
        need_tools "${VSIM:-vsim}"
        mkdir -p "$SIM/work/$run/viewcov"
        cd "$SIM/work/$run/viewcov"
        exec "${VSIM:-vsim}" -viewcov "$db" ;;
    html)
        [[ -s "$out/html/index.html" ]] || fail "Chưa có $out/html/index.html"
        echo "$out/html/index.html"
        if [[ -n ${DISPLAY:-} || -n ${WAYLAND_DISPLAY:-} ]] && command -v xdg-open >/dev/null; then
            xdg-open "$out/html/index.html"
        else
            echo 'Chép cả thư mục html về máy có trình duyệt rồi mở index.html.'
        fi
        exit 0 ;;
    report|coverage) need_tools "$VCOVER" ;;
    *) fail "Lệnh coverage không hợp lệ." ;;
esac
mkdir -p -- "$logs" "$reports"
exec 8< "$reports"
flock -x 8
tmp=$(mktemp -d "$reports/.${name}.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd -- "$tmp"

# Giữ nguyên báo cáo đã xuất nếu một lệnh mới bị lỗi.
if [[ $action == coverage ]]; then
    inputs=()
    for id in "${tests[@]}"; do
        part="$base/top/$id"
        [[ -s "$part.ucdb" && -s "$part.sha256" ]] || fail "Thiếu kết quả $id. Chạy make questa RUN=$run TEST=$id"
        cmp -s "$base/top/TC01.sha256" "$part.sha256" ||
            fail "Đầu vào $id và TC01 khác nhau. Cần chạy cùng phiên bản trong RUN mới."
        inputs+=("$part.ucdb")
    done
    echo "[Gộp] $mode | ${tests[*]}"
    "$VCOVER" merge -out merged.ucdb "${inputs[@]}" 2>&1 | tee "$logs/merge_$mode.log"
    [[ -s merged.ucdb ]] || fail "Không tạo được UCDB gộp."
    mv -f -- merged.ucdb "$db"
fi
[[ -s "$db" ]] || fail "Chưa có $db. Dùng make coverage để gộp hoặc chỉ định TEST."
log="$logs/report_$name.log"
echo "[Báo cáo] $name | $db" | tee "$log"

export_txt() {
    local file=$1
    shift
    "$VCOVER" report "$@" -output "$file" "$db" 2>&1 | tee -a "$log"
    [[ -s "$file" ]] || fail "Thiếu $file. Xem $log"
}

# TXT tổng hợp, chi tiết, các mục chưa đạt và từng loại coverage riêng.
export_txt summary.txt -code "$CODES"
# Thống kê cho toàn bộ DUT để lấy số liệu điền vào Vplan.
if ! "$VCOVER" stats -code "$CODES" "$db" > totals.txt 2>>"$log" || [[ ! -s totals.txt ]]; then
    echo "[Cảnh báo] Thử lấy tổng từ vcover report. Xem $log" | tee -a "$log"
    export_txt totals.txt -totals -byinstance -code "$CODES"
fi
export_txt detail.txt -details -code "$CODES"
if ! "$VCOVER" report -zeros -details -code "$CODES" -output uncovered.txt "$db" >>"$log" 2>&1; then
    fail "Không xuất được mục chưa đạt. Xem $log"
fi
if [[ ! -s uncovered.txt ]]; then
    echo 'vcover không trả dòng nào cho -zeros. Đối chiếu summary.txt trước khi kết luận.' > uncovered.txt
fi
# Một số khối riêng không có FSM hoặc không có biểu thức đủ điều kiện để chấm.
# Giữ số liệu gốc. Không gán 100% cho loại mà công cụ không báo điểm.
for item in s:statement b:branch f:fsm c:condition e:expression; do
    letter=${item%:*}
    file=${item#*:}.txt
    if ! "$VCOVER" report -details -code "$letter" -output "$file" "$db" >>"$log" 2>&1; then
        if [[ $scope == top ]]; then fail "Lỗi xuất $file. Xem $log"; fi
        echo "[Cảnh báo] Kiểm tra $name và $file trong $log" | tee -a "$log"
    fi
    if [[ ! -s "$file" ]]; then
        if [[ $scope == top ]]; then fail "Thiếu $file trên Top. Xem $log"; fi
        echo 'Không có báo cáo riêng cho chỉ tiêu này. Kiểm tra summary.txt và log vcover.' > "$file"
    fi
done

# vcover đặt index.html cùng các tài nguyên trong covhtmlreport.
if ! "$VCOVER" report -html -details -annotate -code "$CODES" "$db" >>"$log" 2>&1 ||
   [[ ! -s covhtmlreport/index.html ]]; then
    echo "[Cảnh báo] Thử HTML không kèm mã nguồn. Xem $log" | tee -a "$log"
    mkdir fallback
    (cd fallback && "$VCOVER" report -html -details -code "$CODES" "$db") >>"$log" 2>&1
    mv -- fallback/covhtmlreport html
else
    mv -- covhtmlreport html
fi
[[ -s html/index.html ]] || fail "Thiếu HTML cho $name. Xem $log"

# Trích nguyên dòng thống kê để nhận biết mục nào chưa có điểm, không tự đổi mẫu số.
{
    echo "QuestaSim | RUN=$run | $name | +cover=$CODES"
    echo 'Đối chiếu cột số mục, số đạt và tỷ lệ trong totals.txt. Dấu -- hoặc N/A cần xem lại.'
    for metric in statement branch fsm condition expression; do
        case $metric in
            statement) pattern='statements?|stmts?' ;;
            branch) pattern='branch(es)?' ;;
            fsm) pattern='fsm|states?|transitions?' ;;
            condition) pattern='conditions?|conds?' ;;
            expression) pattern='expressions?|exprs?' ;;
        esac
        echo "[$metric]"
        if ! grep -Ei "(^|[^a-z])($pattern)([^a-z]|$).*([0-9][[:space:]]*%)" totals.txt; then
            echo "Chưa đọc được tỷ lệ trong totals.txt. Mở $metric.txt và HTML."
        fi
    done
} > metrics.txt

cd "$reports"
# Chỉ thay thế kết quả xuất tự động của đúng tên report này.
mkdir -p -- "$out"
for f in summary totals detail uncovered statement branch fsm condition expression metrics; do
    mv -f -- "$tmp/$f.txt" "$out/$f.txt"
done
if [[ -e "$out/html" ]]; then mv -- "$out/html" "$tmp/old_html"; fi
mv -- "$tmp/html" "$out/html"
printf '[Đã xuất] %s/summary.txt và html/index.html\n' "$out" | tee -a "$log"
if [[ -z "$tc" ]]; then cat "$out/metrics.txt"; fi
