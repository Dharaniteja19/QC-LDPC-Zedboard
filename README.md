# Design and FPGA Implementation of an Optimized Min/Submin Check Node Unit for QC-LDPC Decoders

This project develops a shared minimum/second-minimum check-node unit, verifies its arithmetic against independent models, and integrates it into a pipelined QC-LDPC decoder. Implementation covers the ZedBoard FPGA and a 45 nm standard-cell ASIC flow.

This overview follows **QC_LDPC_Project_Report_v2.pdf**, dated 27 November 2026.

**Authors** — Dharani Teja M (124EC0016) and Narendiran VB (124EC0017)  
**Course** — VLSI System Design Practice, 2026–2027  
**Guide** — Dr. P Ranga Babu  
**Department** — Electronics and Communication Engineering, IIITDM Kurnool

## Configuration

| Parameter | Value |
|---|---|
| Code | IEEE 802.11n QC-LDPC, rate 1/2 |
| Codeword / information bits | 648 / 324 |
| Base matrix / lifting factor | 12 × 24 / 27 |
| Message representation | 8-bit signed fixed point |
| Active check degree | 7 or 8, with an 8-lane interface |
| Processing resources | 14 pipelined cores, two passes per base row |
| Schedule | Flooding with delta APP updates |
| Maximum iterations | 20 |
| FPGA | ZedBoard XC7Z020-CLG484-1, Vivado 2026.1 |
| ASIC | gsclib045, Genus 21.14 and Innovus 21.15 |

## Min/Submin algorithm

For incoming messages, the CNU computes the smallest magnitude, the second order statistic, one minimum index, and the XOR of all sign bits. Each outgoing lane selects the second minimum when its index matches the winning minimum index, and otherwise selects the first minimum. Its sign is the global parity XOR its own input sign.

Equal minima produce equal first and second minima, preserving the excluded-input result. Inactive lanes receive maximum positive magnitude and have masked write enables.

The pipelined path saturates VTC messages to −127 through +127. Magnitude correction uses u − (u >> 2), followed by clipping to 31. CTV messages therefore range from −31 to +31, and their differences fit the signed 7-bit delta path.

## Architecture

| Module | Function |
|---|---|
| check_node_unit.v | Minimum/subminimum reduction, index tracking, sign reconstruction and correction |
| pipe_cnu.v | Registered subtraction, saturation, minimum tree, correction and delta generation |
| ldpc_pipe_core.v | Fourteen cores, QC addressing, APP snapshot and accumulation banks, iteration and parity control |
| demo_rom.v | Stored channel LLRs and expected codewords |
| zed_demo_top.v | Clock generation, controls, frame loading, decoder and result checker |
| zed_soc_top.v | Autonomous decoder demonstration integrated with the configured Zynq PS7 |

The arithmetic pipeline has 12 registered stages. Fourteen cores process 27 lifted checks in two passes with the extra position masked. There are 24 issue slots per window, and drain and control extend the window to 39 clocks.

An APP snapshot supplies consistent inputs while a separate bank accumulates updates. APP storage uses registers and parallel read logic. Stored test frames use BRAM. The demonstration operates autonomously from the configured PS7.

## Functional verification

| Verification | Reported coverage | Outcome |
|---|---|---|
| Independent CNU model | 13,056 vectors over multiple widths and degrees | Pass |
| Directed CNU checks | 37 checks including ties, zero, extremes and correction modes | Pass |
| Streaming pipelined CNU | 20,000 vectors checking CTV, delta and parity alignment | Pass |
| Configurable array | 800 vectors | Pass |
| Full pipelined decoder | 12 frames against an independent model | Pass |
| Post-synthesis and post-route CNU | 20,000 vectors per netlist | Pass |
| Post-synthesis and post-route decoder | 12 frames per netlist | Pass |
| Board interface | Eight frames including loader, checker and LEDs | Pass |

Gate-level verification was functional. SDF-annotated timing simulation remains future work.

<table>
<tr><td align="center"><a href="results/cadence/images/cnu_waveform.png"><img src="results/cadence/images/cnu_waveform.png" width="320" alt="CNU waveform"></a><br><b>CNU waveform</b></td><td align="center"><a href="results/cadence/images/pipe_cnu_waveform.png"><img src="results/cadence/images/pipe_cnu_waveform.png" width="320" alt="Pipelined CNU waveform"></a><br><b>Pipelined CNU waveform</b></td></tr>
<tr><td align="center"><a href="results/cadence/images/ldpc_pipe_core_waveform.png"><img src="results/cadence/images/ldpc_pipe_core_waveform.png" width="320" alt="Decoder waveform"></a><br><b>Decoder waveform</b></td></tr>
</table>

## FPGA implementation

The 100 MHz board oscillator drives an MMCM-generated 142.857 MHz decoder clock.

| Routed metric | Value |
|---|---:|
| Decoder period | 7.000 ns |
| Setup WNS / TNS | +0.172 ns / 0 ns |
| Hold WHS / THS | +0.023 ns / 0 ns |
| Failing setup / hold endpoints | 0 / 0 |
| LUTs | 37,126 (69.79%) |
| Slice registers | 27,103 (25.47%) |
| BRAM tiles | 3 |
| DSPs | 0 |
| DRC / methodology violations | 0 / 0 |
| Total estimated on-chip power | 2.456 W |
| Dynamic / static power | 2.288 W / 0.168 W |
| PS7 power contribution | 1.527 W |

The vectorless power estimate has low confidence. Laboratory power measurements and activity-based estimation remain pending. Timing closure was established at the reported 7 ns operating point.

<table>
<tr><td align="center"><a href="results/vivado/images/vivado_top_schematic.png"><img src="results/vivado/images/vivado_top_schematic.png" width="320" alt="Vivado system schematic"></a><br><b>Vivado system schematic</b></td><td align="center"><a href="results/vivado/images/vivado_device_layout.png"><img src="results/vivado/images/vivado_device_layout.png" width="320" alt="Vivado device layout"></a><br><b>Vivado device layout</b></td></tr>
</table>

## Cadence Genus synthesis

| Block | Constraint | Leaf cells | Cell area (µm²) | Setup slack | Estimated power (mW) |
|---|---|---:|---:|---:|---:|
| check_node_unit | 3.5 ns combinational maximum delay | 939 | 1,567.454 | +0.1 ps | 0.136 |
| pipe_cnu | 5 ns clock | 2,392 | 9,169.362 | +3,022.3 ps | 0.637 |
| ldpc_pipe_core | 5 ns clock | 119,117 | 434,615.994 | +2,195.7 ps | 30.365 |

<table>
<tr><td align="center"><a href="results/cadence/images/ldpc_pipe_core_reports_summary.png"><img src="results/cadence/images/ldpc_pipe_core_reports_summary.png" width="320" alt="Genus decoder summary"></a><br><b>Genus decoder summary</b></td></tr>
</table>

## Cadence Innovus physical design

The flow includes floorplanning, placement, clock-tree synthesis for sequential blocks, routing, in-tool DRC and connectivity checks, and GDSII generation.

| Block | Instances | Setup slack | Hold slack | DRC / connectivity violations | Reported GDSII size |
|---|---:|---:|---:|---|---|
| check_node_unit | 1,734 | +0.132 ns | N/A, combinational | 0 / 0 | 1.1 MB |
| pipe_cnu | 3,947 | +2.997 ns | +0.002 ns | 0 / 0 | 2.4 MB |
| ldpc_pipe_core | 293,987 | +0.394 ns | −0.243 ns | 0 / 0 | 235 MB |

**The decoder core has an open post-route hold violation of −0.243 ns.** The report identifies clock skew between consecutive CTV delay-line stages and approximately 90.5% core density as contributing factors. Lower placement density, clock-skew control and further hold optimization are required.

GDSII sizes are reported project outcomes. The repository provides the associated reports and screenshots. Standalone LVS and foundry rule-deck DRC remain pending.

<table>
<tr><td align="center"><a href="results/cadence/images/ldpc_pipe_core_drc_timing.png"><img src="results/cadence/images/ldpc_pipe_core_drc_timing.png" width="320" alt="Innovus decoder checks"></a><br><b>Innovus decoder checks</b></td></tr>
</table>

## ZedBoard demonstration

Our team programmed the ZedBoard, verified decoder outputs on the board and demonstrated the implementation to faculty.

Program the supplied bitstream through Vivado Hardware Manager over USB-JTAG.

| Control | Function |
|---|---|
| BTNR / BTNC | Reset / start |
| SW[2:0] | Select stored frame 0–7 |
| LED[3:0] | Iteration count saturated at 15 |
| LED[4] / LED[5] | Converged / zero bit errors |
| LED[6] / LED[7] | Done / busy |
| SW[7] / SW[6] | Error-count / exact iteration-count display |
| SW[5:3] | Diagnostic displays, keep off for normal status |

| Frame | Iterations | Converged | Bit errors |
|---|---:|---|---:|
| 0 | 4 | Yes | 0 |
| 1 | 3 | Yes | 0 |
| 2 | 3 | Yes | 0 |
| 3 | 6 | Yes | 0 |
| 4 | 7 | Yes | 0 |
| 5 | 14 | Yes | 0 |
| 6 | 20 | No | 2 |
| 7 | 20 | No | 95 |

These frame outcomes come from board-level simulation. The two difficult noisy frames agree with the model at the iteration limit.

## RTL simulation

Run each pair from the repository root with Icarus Verilog installed.

```sh
iverilog -g2012 -s tb_check_node_unit -o tb_check_node_unit.vvp rtl/check_node_unit.v tb/tb_check_node_unit.v
vvp tb_check_node_unit.vvp

iverilog -g2012 -s tb_cnu_comprehensive -o tb_cnu_comprehensive.vvp rtl/check_node_unit.v tb/tb_cnu_comprehensive.v
vvp tb_cnu_comprehensive.vvp

iverilog -g2012 -s tb_vtc_calc -o tb_vtc_calc.vvp rtl/vtc_calc.v tb/tb_vtc_calc.v
vvp tb_vtc_calc.vvp

iverilog -g2012 -s tb_pipe_cnu -o tb_pipe_cnu.vvp rtl/vtc_calc.v rtl/check_node_unit.v rtl/lane_core.v rtl/pipe_cnu.v tb/tb_pipe_cnu.v
vvp tb_pipe_cnu.vvp

iverilog -g2012 -s tb_ldpc_pipe_core -o tb_ldpc_pipe_core.vvp rtl/pipe_cnu.v rtl/ldpc_pipe_core.v tb/tb_ldpc_pipe_core.v
vvp tb_ldpc_pipe_core.vvp

iverilog -g2012 -s tb_zed_demo -o tb_zed_demo.vvp rtl/pipe_cnu.v rtl/ldpc_pipe_core.v rtl/demo_rom.v rtl/zed_demo_top.v tb/tb_zed_demo.v
vvp tb_zed_demo.vvp
```

The decoder checks 12 frames by default. Each frame uses 648 signed [LLRs](sim/pipe_llr.txt) and 648 [transmitted bits](sim/pipe_exp.txt). The original [model output](sim/pipe_model.txt) records `F frame iterations converged bit_errors`. The test passes only when all three metrics match for every requested frame. The model does not export decoded bit vectors, so the test cannot compare individual decoded bits against the model.

`PERFORMANCE` reports frame and bit errors relative to the transmitted bits. A noisy frame can contain errors and still match the model. Mismatches, timeouts and invalid inputs cause a nonzero exit. Use `+NF=1` for the first frame or supply matching files with `+LLR=...`, `+EXP=...` and `+MODEL=...`.

`tb_zed_demo` prints LED status for frames 0–7. It has no pass/fail check on the decoded data. An invalid range or handshake timeout stops the simulation with `$fatal`.

## Repository and build

| Path | Contents |
|---|---|
| [rtl](rtl) | Verilog RTL |
| [vivado](vivado) | Build, PS7 configuration, implementation and constraint Tcl |
| [results/vivado](results/vivado) | Routed reports, schematic and layout images |
| [results/cadence](results/cadence) | Genus and Innovus reports plus SimVision screenshots |
| [results/fpga](results/fpga) | Bitstream, routed checkpoint and checksums |
| [results/verification](results/verification) | Saved verification logs |

Run from the repository root with Vivado installed for the Zynq-7020 target.

```sh
vivado -mode batch -source vivado/build_board.tcl
```

Board constraints are stored as Tcl files and explicitly assigned XDC file type by the build script. The repository packaging changes have not been rebuilt in Vivado.

## Remaining validation

- Close the full ASIC decoder's hold timing and rerun verification with SDF.
- Perform standalone LVS and rule-deck DRC.
- Measure board power and use representative switching activity for estimation.
- Investigate banked synchronous BRAM for APP storage with corresponding scheduling and verification changes.

## Genus schematics and Innovus layouts

The [Cadence reports](results/cadence) cover synthesis, post-route timing, DRC and connectivity.

### genus

<table>
<tr><td align="center"><a href="results/genus/cnu_schematic.gif"><img src="results/genus/cnu_schematic.gif" width="320" alt="CNU schematic"></a><br><b>CNU schematic</b></td><td align="center"><a href="results/genus/ldpc_pipe_core_schematic.gif"><img src="results/genus/ldpc_pipe_core_schematic.gif" width="320" alt="Decoder core schematic"></a><br><b>Decoder core schematic</b></td></tr>
<tr><td align="center"><a href="results/genus/pipe_cnu_schematic.gif"><img src="results/genus/pipe_cnu_schematic.gif" width="320" alt="Pipelined CNU schematic"></a><br><b>Pipelined CNU schematic</b></td></tr>
</table>

### innovus

<table>
<tr><td align="center"><a href="results/innovus/cnu_floorplan.gif"><img src="results/innovus/cnu_floorplan.gif" width="320" alt="CNU floorplan"></a><br><b>CNU floorplan</b></td><td align="center"><a href="results/innovus/cnu_placed.gif"><img src="results/innovus/cnu_placed.gif" width="320" alt="CNU placed"></a><br><b>CNU placed</b></td></tr>
<tr><td align="center"><a href="results/innovus/cnu_routed.gif"><img src="results/innovus/cnu_routed.gif" width="320" alt="CNU routed"></a><br><b>CNU routed</b></td><td align="center"><a href="results/innovus/ldpc_pipe_core_cts.gif"><img src="results/innovus/ldpc_pipe_core_cts.gif" width="320" alt="Decoder core clock tree"></a><br><b>Decoder core clock tree</b></td></tr>
<tr><td align="center"><a href="results/innovus/ldpc_pipe_core_floorplan.gif"><img src="results/innovus/ldpc_pipe_core_floorplan.gif" width="320" alt="Decoder core floorplan"></a><br><b>Decoder core floorplan</b></td><td align="center"><a href="results/innovus/ldpc_pipe_core_placed.gif"><img src="results/innovus/ldpc_pipe_core_placed.gif" width="320" alt="Decoder core placed"></a><br><b>Decoder core placed</b></td></tr>
<tr><td align="center"><a href="results/innovus/ldpc_pipe_core_routed.gif"><img src="results/innovus/ldpc_pipe_core_routed.gif" width="320" alt="Decoder core routed"></a><br><b>Decoder core routed</b></td><td align="center"><a href="results/innovus/pipe_cnu_cts.gif"><img src="results/innovus/pipe_cnu_cts.gif" width="320" alt="Pipelined CNU clock tree"></a><br><b>Pipelined CNU clock tree</b></td></tr>
<tr><td align="center"><a href="results/innovus/pipe_cnu_floorplan.gif"><img src="results/innovus/pipe_cnu_floorplan.gif" width="320" alt="Pipelined CNU floorplan"></a><br><b>Pipelined CNU floorplan</b></td><td align="center"><a href="results/innovus/pipe_cnu_placed.gif"><img src="results/innovus/pipe_cnu_placed.gif" width="320" alt="Pipelined CNU placed"></a><br><b>Pipelined CNU placed</b></td></tr>
<tr><td align="center"><a href="results/innovus/pipe_cnu_routed.gif"><img src="results/innovus/pipe_cnu_routed.gif" width="320" alt="Pipelined CNU routed"></a><br><b>Pipelined CNU routed</b></td></tr>
</table>
