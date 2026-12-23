foreach v {EXTRA_SS EXTRA_TT EXTRA_FF} { if {![info exists $v]} { set $v {} } }

create_library_set -name libs_ss -timing [concat [list $LIB_SS] $EXTRA_SS]
create_library_set -name libs_tt -timing [concat [list $LIB_TT] $EXTRA_TT]
create_library_set -name libs_ff -timing [concat [list $LIB_FF] $EXTRA_FF]

create_rc_corner -name rc_125 -T 125 -qx_tech_file $QRC
create_rc_corner -name rc_25  -T 25  -qx_tech_file $QRC
create_rc_corner -name rc_0   -T 0   -qx_tech_file $QRC

create_delay_corner -name dc_ss -library_set libs_ss -rc_corner rc_125
create_delay_corner -name dc_tt -library_set libs_tt -rc_corner rc_25
create_delay_corner -name dc_ff -library_set libs_ff -rc_corner rc_0

create_constraint_mode -name cm_func -sdc_files [list $MMMC_SDC]

create_analysis_view -name view_ss -constraint_mode cm_func -delay_corner dc_ss
create_analysis_view -name view_tt -constraint_mode cm_func -delay_corner dc_tt
create_analysis_view -name view_ff -constraint_mode cm_func -delay_corner dc_ff

set_analysis_view -setup [list view_tt] -hold [list view_ff view_tt]
