#!/usr/bin/env bash
# Tổng hợp transcript Xcelium của một RUN. Không đọc kết quả từ QuestaSim.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
run=${1:-}
check_run "$run"
lock_results -s
logs="$SIM/logs/$run/xcelium"
[[ -d "$logs" ]] || fail "Chưa có log Xcelium. Chạy make xcelium RUN=$run"
cd -- "$logs"
# Một thư mục có thể chứa transcript được giữ từ lần mô phỏng trước.
source_run="$run"
if [[ -f source_run.txt ]]; then
    source_run=$(<source_run.txt)
    check_run "$source_run"
fi
exec 8< .
flock -x 8
tmp=$(mktemp -d .summary_XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
txt="$tmp/functional.txt"
csv="$tmp/functional.csv"
printf 'KIỂM THỬ CHỨC NĂNG TRÊN XCELIUM  |  Thư mục %s  |  RUN gốc %s\n\n' "$run" "$source_run" > "$txt"
printf '%-6s %-9s %9s %9s %8s   %s\n' 'ID' 'Kết quả' 'Số check' 'Khung' 'Mốc' 'Phạm vi' >> "$txt"
printf '\xef\xbb\xbfTestcase,Kết quả,Số phép kiểm tra,Khung hoàn thành,Mốc khớp,Phạm vi,Log Xcelium,RUN gốc\n' > "$csv"
total=0
passed=0
bad=0
seen=0
raw_format=0
select_tests all

for tc in "${tests[@]}"; do
    case "$tc" in
        TC01) title='Giải mã dữ liệu từ file' ;;
        TC02) title='Giao tiếp và reset' ;;
        TC03) title='Định thời Top' ;;
        TC04) title='Bộ điều khiển' ;;
        TC05) title='Bộ nhớ khung và quyết định' ;;
        TC06) title='Các thanh ghi path metric' ;;
        TC07) title='Khối ACS' ;;
        TC08) title='Khối truy vết' ;;
        TC09) title='Nhánh mặc định (có force)' ;;
    esac
    log="$tc.log"
    result='NOT RUN'
    checks=''
    frames=''
    cycles=''
    if [[ -f "$log" ]]; then
        seen=$((seen + 1))
        result='REVIEW'
        # Chỉ nhận kết quả khi đúng mã testcase, đúng RUN và có tổng kết của DUT.
        if grep -aEq '\[FAIL\]|\*\* (Fatal|Error):|: \*[EF],' "$log"; then
            result=FAIL
        elif grep -aEq '^TOOL:[[:space:]]+xrun|^\[Xcelium\] TC0[1-9] ' "$log" &&
             grep -aFq "[PASS] $tc | RUN=$source_run |" "$log" &&
             [[ $(grep -acE "^\[DUT\] $tc [|] [1-9][0-9]* " "$log") == 1 ]] &&
             (check_log "$tc" "$log"); then
            checks=$(awk '/^\[DUT\] / {print $4}' "$log")
            frames=$(awk -F' *[|] *' '/^\[DUT\] / && NF==3 {print $3+0}' "$log")
            if [[ $tc =~ ^TC0[3-8]$ ]]; then cycles='41/41'; fi
            result=PASS
            total=$((total + checks))
            if [[ $tc != TC09 ]]; then passed=$((passed + 1)); fi
        fi
        if [[ $result != PASS ]]; then bad=$((bad + 1)); fi
        if grep -aFq '[T%0d]' "$log"; then raw_format=1; fi
    fi
    printf '%-6s %-9s %9s %9s %8s   %s\n' "$tc" "$result" "${checks:--}" "${frames:--}" "${cycles:--}" "$title" >> "$txt"
    printf '%s,%s,%s,%s,"%s",%s,%s,%s\n' "$tc" "$result" "$checks" "$frames" "$cycles" "$title" "$log" "$source_run" >> "$csv"
done

[[ $seen -gt 0 ]] || fail "Không tìm thấy log testcase Xcelium trong $logs."
{
    printf '\nTC01–TC08 đạt %d/8 bài. TC09 là bài bổ sung, kết quả %s.\n' "$passed" "$result"
    printf 'Có %d/9 log. Tổng số phép kiểm tra của các bài PASS, kể cả TC09 nếu đạt, là %d.\n' "$seen" "$total"
    echo 'Dấu - ở cột Khung hoặc Mốc nghĩa là bài này không báo số đếm tương ứng.'
    echo 'Mỗi kết quả lấy từ file TCxx.log cùng thư mục. TC09 dùng force để thử nhánh mặc định.'
    if [[ $raw_format == 1 ]]; then
        echo 'Một số log cũ còn chuỗi định dạng [T%0d]. Xem SHM khi cần đọc từng chu kỳ.'
    fi
} >> "$txt"
mv -f -- "$csv" functional.csv
mv -f -- "$txt" functional.txt
cat functional.txt
echo "[Xcelium] $logs/functional.txt và functional.csv"
if [[ -f source_run.txt && $seen != 9 ]]; then
    fail "Bộ log giữ lại từ $source_run thiếu testcase. Kiểm tra $logs."
fi
[[ $bad == 0 ]] || fail "Có $bad bài FAIL hoặc cần xem lại log."
