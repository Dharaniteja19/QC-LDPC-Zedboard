# ZedBoard (XC7Z020-1CLG484C) constraints for zed_demo_top.
# !! Pin numbers below are from memory of the ZedBoard master constraints. Before programming the board,
# !! compare each line with the official "ZedBoard master XDC" from Digilent/Avnet and use theirs if they differ.
# NOTE: the LEDs are on bank 33, whose voltage follows the VADJ jumper (J18). The master XDC uses LVCMOS33 for them;
#       set J18 to match, or change IOSTANDARD to LVCMOS18 if your jumper is at 1.8 V.

# 100 MHz board clock (bank 13, 3.3 V)
set_property -dict {PACKAGE_PIN Y9 IOSTANDARD LVCMOS33} [get_ports GCLK]
# Clock timing is defined separately in board_clock.xdc.

set_property -dict {PACKAGE_PIN T22 IOSTANDARD LVCMOS33} [get_ports {LED[0]}]
set_property -dict {PACKAGE_PIN T21 IOSTANDARD LVCMOS33} [get_ports {LED[1]}]
set_property -dict {PACKAGE_PIN U22 IOSTANDARD LVCMOS33} [get_ports {LED[2]}]
set_property -dict {PACKAGE_PIN U21 IOSTANDARD LVCMOS33} [get_ports {LED[3]}]
set_property -dict {PACKAGE_PIN V22 IOSTANDARD LVCMOS33} [get_ports {LED[4]}]
set_property -dict {PACKAGE_PIN W22 IOSTANDARD LVCMOS33} [get_ports {LED[5]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS33} [get_ports {LED[6]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {LED[7]}]

set_property -dict {PACKAGE_PIN F22 IOSTANDARD LVCMOS18} [get_ports {SW[0]}]
set_property -dict {PACKAGE_PIN G22 IOSTANDARD LVCMOS18} [get_ports {SW[1]}]
set_property -dict {PACKAGE_PIN H22 IOSTANDARD LVCMOS18} [get_ports {SW[2]}]
set_property -dict {PACKAGE_PIN F21 IOSTANDARD LVCMOS18} [get_ports {SW[3]}]
set_property -dict {PACKAGE_PIN H19 IOSTANDARD LVCMOS18} [get_ports {SW[4]}]
set_property -dict {PACKAGE_PIN H18 IOSTANDARD LVCMOS18} [get_ports {SW[5]}]
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS18} [get_ports {SW[6]}]
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS18} [get_ports {SW[7]}]

# Push buttons (bank 34, 1.8 V): BTNC = start, BTNR = reset
set_property -dict {PACKAGE_PIN P16 IOSTANDARD LVCMOS18} [get_ports BTNC]
set_property -dict {PACKAGE_PIN R18 IOSTANDARD LVCMOS18} [get_ports BTNR]

set_false_path -from [get_ports {BTNC BTNR SW[*]}]
set_false_path -to   [get_ports {LED[*]}]
