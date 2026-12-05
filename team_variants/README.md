# Team decoder variants

These SystemVerilog RTL sources and saved reports come from [Narendiran2005vb/QC-LDPC-Decoder](https://github.com/Narendiran2005vb/QC-LDPC-Decoder). They preserve the source set associated with the team comparison. The top-level repository documents our later Verilog board implementation.

[Comparison results](result.md) cover board, pipelined, generated layered, and serial variants. The parallel variant has no saved report.

From this directory, synthesize a core with:

```sh
vivado -mode batch -source vivado/run_synth.tcl -tclargs pipe impl
```

Use zed, serial, or par in place of pipe for the corresponding core. The clock constraint is stored in clk.tcl and read through Vivado read_xdc. The Genus script requires GENUS_LIB_DIR and the named standard-cell library. Imported flows have not been rerun for this publication.

The original simulation instructions require the testbenches and reference software available in the linked team repository.
