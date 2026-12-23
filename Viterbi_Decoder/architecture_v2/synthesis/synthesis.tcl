# Chạy từng macro trong thư mục riêng, giữ nguyên các kết quả cũ.
if {$argc != 1 || ![regexp {^[A-Za-z0-9][A-Za-z0-9_-]*$} [lindex $argv 0]]} {
    error "Cách dùng: tclsh synthesis/synthesis.tcl TEN_RUN"
}
set syn [file dirname [file normalize [info script]]]
set root [file dirname $syn]
set run [file join $syn runs [lindex $argv 0]]
if {[file exists $run]} { error "Thư mục đã tồn tại $run" }
if {[auto_execok genus] eq ""} { error "Chưa nạp môi trường Genus" }
if {[info exists ::env(VITERBI_PDK)] && $::env(VITERBI_PDK) ne ""} {
    set ::env(VITERBI_PDK) [file normalize $::env(VITERBI_PDK)]
}
file mkdir [file join $syn runs]
exec mkdir -- $run
file mkdir [file join $run outputs] [file join $run reports]
foreach block {viterbi_controller frame_survivor_bank path_metric_bank add_compare_select_unit traceback_unit} {
    set work [file join $run blocks $block]
    file mkdir $work
    cd $work
    set script [file join $syn blocks $block genus.tcl]
    exec genus -no_gui -batch -abort_on_error -files $script >@stdout 2>@stderr
    foreach ext {v sdc} {
        file copy [file join outputs $block.$ext] [file join $run outputs]
    }
    foreach report {area gates power qor timing} {
        set name report_${report}.rpt
        file copy [file join reports $name] [file join $run reports ${block}_$name]
    }
}
# Top chỉ nối các macro. Dùng SDC cấp Top từ constraints.
file copy [file join $root rtl viterbi_top.v] [file join $run outputs viterbi_top.v]
file copy [file join $root constraints constraints.sdc] [file join $run outputs viterbi_top.sdc]
puts "Đã lưu kết quả trong $run"
