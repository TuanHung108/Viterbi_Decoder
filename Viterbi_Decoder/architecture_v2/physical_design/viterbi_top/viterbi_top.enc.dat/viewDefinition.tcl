if {![namespace exists ::IMEX]} { namespace eval ::IMEX {} }
set ::IMEX::dataVar [file dirname [file normalize [info script]]]
set ::IMEX::libVar ${::IMEX::dataVar}/libs

create_library_set -name libs_ss\
   -timing\
    [list ${::IMEX::libVar}/mmmc/sky130_ss_1.62_125_nldm.lib\
    ${::IMEX::libVar}/mmmc/viterbi_controller_ss.lib\
    ${::IMEX::libVar}/mmmc/frame_survivor_bank_ss.lib\
    ${::IMEX::libVar}/mmmc/path_metric_bank_ss.lib\
    ${::IMEX::libVar}/mmmc/add_compare_select_unit_ss.lib\
    ${::IMEX::libVar}/mmmc/traceback_unit_ss.lib]
create_library_set -name libs_tt\
   -timing\
    [list ${::IMEX::libVar}/mmmc/sky130_tt_1.8_25_nldm.lib\
    ${::IMEX::libVar}/mmmc/viterbi_controller_tt.lib\
    ${::IMEX::libVar}/mmmc/frame_survivor_bank_tt.lib\
    ${::IMEX::libVar}/mmmc/path_metric_bank_tt.lib\
    ${::IMEX::libVar}/mmmc/add_compare_select_unit_tt.lib\
    ${::IMEX::libVar}/mmmc/traceback_unit_tt.lib]
create_library_set -name libs_ff\
   -timing\
    [list ${::IMEX::libVar}/mmmc/sky130_ff_1.98_0_nldm.lib\
    ${::IMEX::libVar}/mmmc/viterbi_controller_ff.lib\
    ${::IMEX::libVar}/mmmc/frame_survivor_bank_ff.lib\
    ${::IMEX::libVar}/mmmc/path_metric_bank_ff.lib\
    ${::IMEX::libVar}/mmmc/add_compare_select_unit_ff.lib\
    ${::IMEX::libVar}/mmmc/traceback_unit_ff.lib]
create_rc_corner -name rc_25\
   -preRoute_res 1\
   -postRoute_res 1\
   -preRoute_cap 1\
   -postRoute_cap 1\
   -postRoute_xcap 1\
   -preRoute_clkres 0\
   -preRoute_clkcap 0\
   -T 25\
   -qx_tech_file ${::IMEX::libVar}/mmmc/rc_25/qrcTechFile_RCgen
create_rc_corner -name rc_0\
   -preRoute_res 1\
   -postRoute_res 1\
   -preRoute_cap 1\
   -postRoute_cap 1\
   -postRoute_xcap 1\
   -preRoute_clkres 0\
   -preRoute_clkcap 0\
   -T 0\
   -qx_tech_file ${::IMEX::libVar}/mmmc/rc_25/qrcTechFile_RCgen
create_rc_corner -name rc_125\
   -preRoute_res 1\
   -postRoute_res 1\
   -preRoute_cap 1\
   -postRoute_cap 1\
   -postRoute_xcap 1\
   -preRoute_clkres 0\
   -preRoute_clkcap 0\
   -T 125\
   -qx_tech_file ${::IMEX::libVar}/mmmc/rc_25/qrcTechFile_RCgen
create_delay_corner -name dc_ss\
   -library_set libs_ss\
   -rc_corner rc_125
create_delay_corner -name dc_tt\
   -library_set libs_tt\
   -rc_corner rc_25
create_delay_corner -name dc_ff\
   -library_set libs_ff\
   -rc_corner rc_0
create_constraint_mode -name cm_func\
   -sdc_files\
    [list ${::IMEX::dataVar}/mmmc/modes/cm_func/cm_func.sdc]
create_analysis_view -name view_ss -constraint_mode cm_func -delay_corner dc_ss
create_analysis_view -name view_tt -constraint_mode cm_func -delay_corner dc_tt -latency_file ${::IMEX::dataVar}/mmmc/views/view_tt/latency.sdc
create_analysis_view -name view_ff -constraint_mode cm_func -delay_corner dc_ff -latency_file ${::IMEX::dataVar}/mmmc/views/view_ff/latency.sdc
set_analysis_view -setup [list view_tt] -hold [list view_ff view_tt]
