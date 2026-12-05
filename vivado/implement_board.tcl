# Direct implementation avoids the project launcher's deprecated write_hwdef.
# Called with a synthesized design already open. No severity overrides.
proc implement_zed_board {out} {
    file mkdir $out
    opt_design
    place_design
    phys_opt_design
    route_design
    finish_zed_board $out
}

proc finish_zed_board {out} {
    file mkdir $out
    report_utilization -file [file join $out util_impl.rpt]
    report_timing_summary -delay_type min_max -max_paths 10 -file [file join $out timing_impl.rpt]
    report_drc -file [file join $out drc_impl.rpt]
    report_methodology -file [file join $out methodology_impl.rpt]
    # Accept only a clean implementation; do not waive or downgrade rules.
    foreach name {drc_impl.rpt methodology_impl.rpt} {
        set fd [open [file join $out $name] r]
        set report [read $fd]
        close $fd
        if {![regexp {Checks found:\s+0\s} $report]} {
            error "Implementation checks are not clean: inspect $name"
        }
    }
    report_clock_interaction -file [file join $out clocks_impl.rpt]
    # Vectorless PL power estimate for normal operation: buttons released
    # and the MMCM locked. These are activity-model
    # assumptions only; they do not alter timing, circuitry or DRC severity.
    set_switching_activity -static_probability 0 -toggle_rate 0 [get_ports BTNR]
    set stable_high [get_nets -quiet -hierarchical -filter {NAME =~ *locked}]
    if {[llength $stable_high]} {
        set_switching_activity -static_probability 1 -toggle_rate 0 $stable_high
    }
    # Synthesis can rename/invert the RTL reset net. Model the implemented
    # 7-series asynchronous CLR/PRE controls instead: both are inactive low.
    # This estimate excludes the short reset interval at frame initialization.
    set reset_pins [get_pins -quiet -hierarchical -filter {REF_PIN_NAME == CLR || REF_PIN_NAME == PRE}]
    set reset_nets [get_nets -quiet -of_objects $reset_pins]
    foreach n $reset_nets {
        set drivers [get_pins -quiet -of_objects $n -filter {DIRECTION == OUT}]
        set constant_cells [get_cells -quiet -of_objects $drivers -filter {REF_NAME == GND || REF_NAME == VCC}]
        if {[llength $constant_cells]} { continue }
        if {![string match *<const*> $n]} {
            set_switching_activity -static_probability 0 -toggle_rate 0 $n
        }
    }
    # The power advisor otherwise assigns ~88% assertion to the CNU flush
    # flag. During steady decoding S_RUN this flag is inactive; initialization
    # energy is outside this explicitly defined operating-point estimate.
    set flush_cells [get_cells -quiet -hierarchical -filter {NAME =~ *flush_reg}]
    if {[llength $flush_cells]} {
        set flush_q [get_pins -quiet -of_objects $flush_cells -filter {REF_PIN_NAME == Q}]
        set flush_nets [get_nets -quiet -of_objects $flush_q]
        if {[llength $flush_nets]} {
            set_switching_activity -static_probability 0 -toggle_rate 0 $flush_nets
        }
    }
    report_power -file [file join $out power_impl.rpt]
    foreach check {max min} {
        set paths [get_timing_paths -delay_type $check -max_paths 1]
        if {[llength $paths] == 0} { error "No $check timing paths found" }
        if {[get_property SLACK [lindex $paths 0]] < 0} {
            error "Routed $check timing failed; inspect timing_impl.rpt"
        }
    }
    write_checkpoint -force [file join $out zed_soc_top_routed.dcp]
    write_bitstream -force [file join $out zed_soc_top.bit]
    puts "Completed implementation: [file join $out zed_soc_top.bit]"
}
