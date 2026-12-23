set root [file normalize [file join [file dirname [file normalize [info script]]] .. .. ..]]
set pdk $root
if {[info exists ::env(VITERBI_PDK)] && $::env(VITERBI_PDK) ne ""} {
    set pdk [file normalize $::env(VITERBI_PDK)]
}
set_db init_lib_search_path [list [file join $pdk lib]]
set_db init_hdl_search_path [list [file join $root rtl]]
read_libs sky130_ss_1.62_125_nldm.lib
set_db [get_db lib_cells *SDFF*] .dont_use true
read_hdl add_compare_select_unit.v
elaborate add_compare_select_unit
read_sdc [file join $root constraints add_compare_select_unit.sdc]
set_db syn_generic_effort high
set_db syn_map_effort high
set_db syn_opt_effort high
syn_generic
syn_map
syn_opt
file mkdir reports outputs
report_timing -nworst 5 > reports/report_timing.rpt
report_gates            > reports/report_gates.rpt
report_area             > reports/report_area.rpt
report_power            > reports/report_power.rpt
report_qor              > reports/report_qor.rpt
write_hdl               > outputs/add_compare_select_unit.v
write_sdc               > outputs/add_compare_select_unit.sdc
exit
