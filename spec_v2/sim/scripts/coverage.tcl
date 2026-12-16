# IMC đọc database của một testcase hoặc của nhóm testcase đã gộp.
set db $::env(VIT_DB)
set action $::env(VIT_ACTION)

# Gộp dữ liệu coverage của các testcase.
if {$action eq "merge"} {
    set cmd [list merge]

    foreach tc $::env(VIT_INPUTS) {
        lappend cmd [file join [file dirname $db] $tc]
    }

    lappend cmd -out $db
    eval $cmd
}

# Nạp database coverage.
load -run $db

# Xuất báo cáo tổng hợp và báo cáo chi tiết.
if {$action ne "imc"} {
    set summary [file join $::env(VIT_OUT) summary.txt]
    set detail  [file join $::env(VIT_OUT) detail.txt]

    report -summary -inst *... -metrics all -out $summary
    report -detail  -inst *... -metrics all -all -out $detail

    # Kiểm tra hai file báo cáo đã được tạo và có dữ liệu.
    foreach path [list $summary $detail] {
        if {![file isfile $path] || [file size $path] == 0} {
            error "IMC chưa ghi được file $path"
        }
    }

    puts {VITERBI_IMC_REPORTS_OK}
    puts {[IMC] Đã ghi đủ hai báo cáo.}
}