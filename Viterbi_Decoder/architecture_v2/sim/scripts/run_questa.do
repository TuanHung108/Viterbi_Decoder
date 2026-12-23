# Chạy tại viterbi_project/sim bằng PowerShell
# vsim -c -do "do scripts/run_questa.do thu01"
# Nếu đã có chín UCDB, chỉ xuất lại báo cáo
# vsim -c -do "do scripts/run_questa.do round1 report"

namespace eval ::vit {
    variable sim [file normalize [pwd]]
    variable root [file dirname $sim]
    variable codes bcefs
    variable cases {
        {TC01 top  tb_top         tb_top/tb_top.sv}
        {TC02 top  tb_top         tb_top/tb_top.sv}
        {TC03 top  tb_top         tb_top/tb_top.sv}
        {TC04 unit tb_controller  tests/TC04_controller.sv}
        {TC05 unit tb_frame_bank  tests/TC05_frame_bank.sv}
        {TC06 unit tb_metric_bank tests/TC06_metric_bank.sv}
        {TC07 unit tb_acs         tests/TC07_acs.sv}
        {TC08 unit tb_traceback   tests/TC08_traceback.sv}
        {TC09 top  tb_top         tb_top/tb_top.sv}
    }
}

proc ::vit::need {path} {
    if {![file isfile $path] || [file size $path] == 0} {
        error "Thiếu file hoặc file rỗng: $path"
    }
}

proc ::vit::readFile {path} {
    need $path
    set f [open $path r]
    set text [read $f]
    close $f
    return $text
}

proc ::vit::writeFile {path text} {
    set f [open $path w]
    fconfigure $f -encoding utf-8
    puts $f $text
    close $f
}

# Gọi đúng chương trình của QuestaSim, ghi cả stdout lẫn stderr.
proc ::vit::call {log tool args} {
    variable bin
    set command [concat $bin($tool) $args]
    set f [open $log a]
    fconfigure $f -encoding utf-8
    puts $f $command
    set rc [catch {exec {*}$command 2>@1} output]
    puts $f $output
    close $f
    if {$rc} {error "$tool gặp lỗi. Xem $log\n[string range $output end-900 end]"}
    return $output
}

proc ::vit::simulate {row} {
    variable work
    variable cov
    variable logs
    variable sim
    variable root
    variable codes
    variable rtl
    lassign $row tc scope top entry
    set dir [file join $work $tc]
    set log [file join $logs $tc.log]
    set db [file join $cov $scope $tc.ucdb]
    puts "QuestaSim | $tc | /$top/dut | +cover=$codes"
    file mkdir $dir
    cd $dir
    set ini [file join $dir modelsim.ini]
    call $log vlib work
    call $log vmap -c
    call $log vmap -modelsimini $ini work [file join $dir work]
    # Chỉ bật coverage khi biên dịch RTL.
    call $log vlog -modelsimini $ini -work work -timescale 1ns/1ps +cover=$codes {*}$rtl
    call $log vlog -modelsimini $ini -work work -sv \
        +incdir+$root/tb/tb_top +incdir+$root/tb/tests \
        $root/tb/tb_top/viterbi_tb_if.sv $root/tb/$entry

    set ::env(VIT_DUT) /$top/dut
    set ::env(VIT_CODES) $codes
    set ::env(VIT_TC) $tc
    file copy [file join $sim scripts simulate.do] simulate.do
    set transcript [call $log vsim -modelsimini $ini -c -t 1ps -coverage \
        -voptargs=+acc -onfinish exit work.$top +TEST=$tc \
        +DATA_DIR=$root/data +WAVE_DIR=$root/data/spec_waveform -do {do simulate.do}]

    set pattern [format {^[# \t]*\[DUT\] +%s +\| +[1-9][0-9]* } $tc]
    if {[regexp {\[FAIL\]|\*\* (Fatal|Error):} $transcript] ||
        ![regexp -line $pattern $transcript]} {
        error "$tc thiếu tổng kết hợp lệ hoặc có lỗi. Xem $log"
    }
    if {[regexp {^TC0[3-8]$} $tc] && [string first "41/41" $transcript] < 0} {
        error "$tc chưa khớp đủ 41 mốc. Xem $log"
    }
    need result.ucdb
    file rename result.ucdb $db
    cd $sim
    puts "Đã lưu $db"
}

proc ::vit::report {name scope} {
    variable cov
    variable logs
    variable codes
    set db [file join $cov $scope $name.ucdb]
    need $db
    variable htmlDir
    set out [file join $cov reports $name]
    set log [file join $logs report_$name.log]
    file mkdir $out
    cd $out
    puts "Xuất báo cáo $name"
    foreach {filename options} {
        summary.txt   {}
        detail.txt    {-details}
        uncovered.txt {-zeros -details}
    } {
        call $log vcover report {*}$options -code $codes -output $filename $db
        if {$filename ne "uncovered.txt"} {need $filename}
        if {$filename eq "uncovered.txt" && (![file exists $filename] || ![file size $filename])} {
            writeFile $filename "Không có dòng nào từ -zeros. Kiểm tra thêm summary.txt."
        }
    }
    if {[catch {set stats [call $log vcover stats -code $codes $db]}] ||
        [string trim $stats] eq ""} {
        call $log vcover report -totals -byinstance -code $codes -output totals.txt $db
    } else {
        writeFile totals.txt $stats
    }
    need totals.txt
    set metrics "QuestaSim | $name | +cover=$codes\n"
    foreach {letter metric key} {
        s statement  {statements?|stmts?}
        b branch     {branch(es)?}
        f fsm        {fsm|states?|transitions?}
        c condition  {conditions?|conds?}
        e expression {expressions?|exprs?}
    } {
        if {[catch {
            call $log vcover report -details -code $letter -output $metric.txt $db
            need $metric.txt
        } err]} {
            if {$scope eq "top"} {error $err}
            writeFile $metric.txt "Không có báo cáo riêng. Xem summary.txt và $log"
        }
        append metrics "\n$metric\n"
        set found 0
        foreach line [split [readFile totals.txt] "\n"] {
            if {[regexp -nocase "\\m($key)\\M" $line] && [regexp {[0-9]+\.[0-9]+%?\s*$} $line]} {
                append metrics "$line\n"
                set found 1
            }
        }
        if {!$found} {append metrics "Đối chiếu $metric.txt và HTML.\n"}
    }
    writeFile metrics.txt $metrics
    # QuestaSim 10.7c tạo cả trang chính và tài nguyên trong covhtmlreport.
    call $log vcover report -html -details -code $codes $db
    need covhtmlreport/index.html
    file mkdir $htmlDir
    set dest [file join $htmlDir $name]
    if {[file exists $dest]} {
        file rename $dest $dest.old_[clock seconds]_[pid]
    }
    file rename covhtmlreport $dest
    need [file join $dest index.html]
}

proc ::vit::main {run action} {
    variable root
    variable sim
    variable bin
    variable work
    variable cov
    variable logs
    variable rtl
    variable cases
    if {![regexp {^[A-Za-z0-9_-]+$} $run] || $action ni {all report}} {
        error "Cú pháp: do scripts/run_questa.do round1 ?report?"
    }
    need [file join $sim scripts simulate.do]
    set logs [file join $sim logs $run questa]
    set cov [file join $root cov_store $run]
    variable htmlDir [file join $root coverage_html $run]
    set work [file join $sim work $run questa]
    set tools {vcover}
    if {$action eq "all"} {lappend tools vlib vmap vlog vsim}
    foreach tool $tools {
        set bin($tool) [auto_execok $tool]
        if {![llength $bin($tool)]} {error "Không tìm thấy $tool trong PATH."}
    }

    if {$action eq "all"} {
        set rtl {}
        foreach name [split [readFile [file join $root rtl files.f]] "\n"] {
            set name [string trim $name]
            if {$name eq ""} {continue}
            set path [file join $root rtl $name]
            need $path
            lappend rtl $path
        }
        if {![llength $rtl]} {error "Danh sách RTL rỗng."}
        foreach path {tb/tb_top/viterbi_tb_if.sv data/input.txt data/output.txt} {
            need [file join $root $path]
        }
        foreach row $cases {
            lassign $row tc scope top entry
            need [file join $root tb $entry]
            foreach path [list $work/$tc $cov/$scope/$tc.ucdb $logs/$tc.log] {
                if {[file exists $path]} {
                    error "Đã có $path. Chọn tên RUN mới hoặc dùng report nếu đủ chín UCDB."
                }
            }
        }
        file mkdir $logs $work $cov/top $cov/unit
        foreach row $cases {simulate $row}
    }

    # Gộp riêng các testcase Top. TC09 có force nên tách khỏi kết quả chính.
    foreach row $cases {
        lassign $row tc scope
        need $cov/$scope/$tc.ucdb
    }
    file mkdir $logs $cov/reports
    cd $cov/top
    set stamp [clock format [clock seconds] -format %Y%m%d_%H%M%S]_[pid]
    foreach {name tests} {
        top_normal    {TC01 TC02 TC03}
        with_defaults {TC01 TC02 TC03 TC09}
    } {
        set inputs {}
        foreach tc $tests {lappend inputs $tc.ucdb}
        set tmp $name.$stamp.ucdb
        call $logs/merge_$name.log vcover merge -out $tmp {*}$inputs
        need $tmp
        file rename -force $tmp $name.ucdb
    }
    set failed {}
    foreach row [concat {{top_normal top} {with_defaults top}} $cases] {
        lassign $row name scope
        cd $cov/reports
        if {[file exists $name]} {file rename $name $name.old_$stamp}
        if {[catch {report $name $scope} msg]} {
            puts stderr "$name | $msg"
            lappend failed $name
        }
    }
    if {[llength $failed]} {
        error "Cần kiểm tra báo cáo $failed. Đã giữ UCDB. Có thể chạy lại với tùy chọn report."
    }
    puts "Đã xuất UCDB, TXT và HTML. Báo cáo chính: $htmlDir/top_normal/index.html"
}

# Đối số của lệnh do trong cửa sổ Transcript của QuestaSim.
set vitRun run_[clock format [clock seconds] -format %Y%m%d_%H%M%S]
set vitMode all
if {[info exists 1]} {set vitRun [set 1]}
if {[info exists 2]} {set vitMode [set 2]}
set vitStatus [catch {::vit::main $vitRun $vitMode} vitMessage]
cd $::vit::sim
if {$vitStatus} {puts stderr "Lỗi: $vitMessage"}
quit -f -code $vitStatus
