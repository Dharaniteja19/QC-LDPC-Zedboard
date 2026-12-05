# Add a real, board-configured PS7 alongside the existing PL decoder.
# Source after adding the project RTL. Returns generated wrapper top name.
proc create_zed_system {root} {
    create_ip -name processing_system7 -vendor xilinx.com -library ip -version 5.5 -module_name zed_ps7
    set ps [get_ips zed_ps7]
    set ipdef [get_ipdefs xilinx.com:ip:processing_system7:5.5]
    set ipxml [get_property XML_FILE_NAME $ipdef]
    set preset [file join [file dirname $ipxml] preset ZedBoard.tcl]
    if {![file exists $preset]} { error "Installed PS7 ZedBoard preset missing: $preset" }
    # Read AMD's installed board-specific configuration dictionary. The
    # preset GUI callback itself requires a board-repository registration;
    # extracting its returned dictionary avoids inventing hardware values.
    namespace eval ::zed_preset [list source $preset]
    set body [info body ::zed_preset::apply_preset]
    set first [string first {[dict create} $body]
    set last [string last {]} $body]
    if {$first < 0 || $last <= $first} { error "Unrecognized ZedBoard preset format" }

    set config [eval [string range $body [expr {$first+1}] [expr {$last-1}]]]
    set_property -dict $config $ps
    # Decoder stays autonomous in PL; no AXI or PS fabric clock is required.
    set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 0 CONFIG.PCW_USE_M_AXI_GP1 0 \
        CONFIG.PCW_EN_CLK0_PORT 0 CONFIG.PCW_EN_CLK1_PORT 0 \
        CONFIG.PCW_EN_CLK2_PORT 0 CONFIG.PCW_EN_CLK3_PORT 0 \
        CONFIG.PCW_EN_RST0_PORT 0 CONFIG.PCW_EN_RST1_PORT 0 \
        CONFIG.PCW_EN_RST2_PORT 0 CONFIG.PCW_EN_RST3_PORT 0 \
        CONFIG.PCW_TTC0_PERIPHERAL_ENABLE 0] $ps
    generate_target all $ps
    # Project-mode IP synthesis uses a managed run; synth_ip is a

    create_ip_run [get_files -all */zed_ps7.xci]
    launch_runs zed_ps7_synth_1 -jobs 2
    wait_on_run zed_ps7_synth_1
    set wrapper [file normalize [file join $root rtl zed_soc_top.v]]
    if {[llength [get_files -quiet $wrapper]] == 0} {
        add_files -norecurse $wrapper
    }
    return zed_soc_top
}
