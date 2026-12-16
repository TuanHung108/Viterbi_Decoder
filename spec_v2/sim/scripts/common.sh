#!/usr/bin/env bash
# Dùng cùng quy tắc đặt tên cho mô phỏng, mở kết quả và dọn thư mục.
SIM=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
ROOT=$(dirname -- "$SIM")
SCRIPT="$SIM/scripts"

fail() {
    printf '[LỖI] %s\n' "$*" >&2
    exit 2
}

check_run() {
    local LC_ALL=C
    [[ ${1:-} =~ ^[A-Za-z0-9_-]+$ ]] || fail 'Cần RUN cụ thể, chỉ gồm chữ không dấu, chữ số, dấu gạch dưới hoặc gạch ngang.'
}

check_test() {
    [[ ${1:-} =~ ^TC0[1-9]$ ]] || fail "Tên testcase phải từ TC01 đến TC09."
}

cov_base() {
    local dir=${3:-$SIM/coverage/$1}
    case "$2" in
        TC0[4-8]) printf '%s/unit/%s\n' "$dir" "$2" ;;
        *)        printf '%s/top\n' "$dir" ;;
    esac
}

has_ucd() {
    local f
    [[ -d "$1" ]] || return 1
    f=$(find "$1" -type f -name '*.ucd' -size +0c -print -quit) || return 1
    [[ -n "$f" ]]
}

# Dùng khóa thư mục, không tạo file khóa. Nhiều bài có thể cùng đọc hoặc ghi kết quả.
lock_results() {
    command -v flock >/dev/null || fail "Cần lệnh flock của Linux."
    exec 9< "$SIM"
    flock -n "$1" 9 || fail "Đang có tiến trình mô phỏng, đọc báo cáo hoặc dọn thư mục."
}
