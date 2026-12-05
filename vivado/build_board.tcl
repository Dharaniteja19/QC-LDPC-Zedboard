# ZedBoard build: 100 MHz input, 7 ns decoder clock.
# Run from the project root: source vivado/build_board.tcl
# Outputs: vivado/reports_board_ps7_ip/
set root [file normalize [file join [file dirname [info script]] ..]]
set mods [list demo_rom ldpc_pipe_core pipe_cnu ldpc_core_zed vtc_calc check_node_unit lane_core core_array zed_demo_top]
set proj_dir [file join $root vivado proj_board_ps7_ip]
set out [file join $root vivado reports_board_ps7_ip]
file mkdir $out
create_project -force zed_demo $proj_dir -part xc7z020clg484-1
foreach m $mods {
    set f [file join $root rtl ${m}.v]
    if {![file exists $f]} { error "missing RTL file: $f" }
    add_files -norecurse $f
}
set_property file_type Verilog [get_files -of_objects [get_filesets sources_1]]
add_files -fileset constrs_1 -norecurse [file join $root vivado zed_demo.tcl]
set_property file_type XDC [get_files zed_demo.tcl]
set_property USED_IN_SYNTHESIS false [get_files zed_demo.tcl]
add_files -fileset constrs_1 -norecurse [file join $root vivado board_clock.tcl]
set_property file_type XDC [get_files board_clock.tcl]
source [file join $root vivado create_zed_system.tcl]
set top [create_zed_system $root]
set_property top $top [current_fileset]
update_compile_order -fileset sources_1
if {[info exists argv] && [lsearch -exact $argv prepare] >= 0} {
    puts "Prepared validated ZedBoard PS7 project: $proj_dir"
    return
}

launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1
report_utilization    -file [file join $out util_synth.rpt]
report_utilization    -hierarchical -file [file join $out util_hier_synth.rpt]
report_timing_summary -delay_type max -max_paths 5 -file [file join $out timing_synth.rpt]

source [file join $root vivado implement_board.tcl]
implement_zed_board $out


