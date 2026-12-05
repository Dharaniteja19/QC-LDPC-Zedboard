# Board oscillator is 100 MHz. MMCM output clocks are derived by Vivado.
create_clock -period 10.000 -name GCLK [get_ports GCLK]
