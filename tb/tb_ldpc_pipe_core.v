`timescale 1ns/1ps
// Frame-by-frame testbench for ldpc_pipe_core: loads sim/pipe_llr.txt block by block, starts the decoder, reads the decisions
// back block by block and prints  F <idx> <iterations> <converged> <bit_errors>  (same format as sim/pipe_model.txt).
// +LLR=<file> +EXP=<file> +MODEL=<file> +NF=<frames> (default 12)
module tb_ldpc_pipe_core;
    localparam N = 648, Z = 27, NB = 24;
    reg clk = 0, rst_n = 0, ld_en = 0, start = 0;
    reg [4:0] ld_blk = 0, out_blk = 0;
    reg [Z*8-1:0] ld_data = 0;
    wire ready, converged; wire [4:0] iters_used; wire [Z-1:0] out_bits;
    ldpc_pipe_core dut (.clk(clk), .rst_n(rst_n), .ld_en(ld_en), .ld_blk(ld_blk), .ld_data(ld_data), .start(start),
                        .ready(ready), .converged(converged), .iters_used(iters_used), .out_blk(out_blk), .out_bits(out_bits));
    always #5 clk = ~clk;
    task tick; begin @(posedge clk); #1; end endtask       // inputs change 1 ns AFTER the edge: no race with the decoder
    reg [1023:0] llr_file, exp_file, model_file, row;
    reg [63:0] extra;
    integer fd_m, idx, ref_iters, ref_conv, ref_errors, mismatches;
    integer nf, f, b, t, tmp, code, fd_l, fd_e, errors, cycles, tot_err, bad_frames, tot_iters, last_cycles;
    reg [7:0] llr [0:N-1];
    reg       expv [0:N-1];
    initial begin
        if (!$value$plusargs("LLR=%s", llr_file)) llr_file = "sim/pipe_llr.txt";
        if (!$value$plusargs("EXP=%s", exp_file)) exp_file = "sim/pipe_exp.txt";
        if (!$value$plusargs("NF=%d", nf)) nf = 12;
        if (!(nf > 0)) $fatal(1, "NF must be positive");
        fd_l = $fopen(llr_file, "r"); fd_e = $fopen(exp_file, "r");
        if (fd_l == 0 || fd_e == 0) $fatal(1, "cannot open vector files: %0s, %0s", llr_file, exp_file);
        if (!$value$plusargs("MODEL=%s", model_file)) model_file = "sim/pipe_model.txt";
        fd_m = $fopen(model_file, "r");
        if (!fd_m) $fatal(1, "Cannot open model file: %0s", model_file);
        mismatches = 0;
        tot_err = 0; bad_frames = 0; tot_iters = 0;
        for (f = 0; f < nf; f = f + 1) begin
            if (!$fgets(row, fd_m)) $fatal(1, "Missing model frame %0d", f);
            code = $sscanf(row, "F %d %d %d %d %s", idx, ref_iters, ref_conv, ref_errors, extra);
            if (code != 4 || idx !== f || ^{ref_iters, ref_conv, ref_errors} === 1'bx ||
                ref_iters < 1 || ref_iters > 20 || ref_conv < 0 || ref_conv > 1 ||
                ref_errors < 0 || ref_errors > N)
                $fatal(1, "Invalid model record for frame %0d", f);
            for (t = 0; t < N; t = t + 1) begin
                code = $fscanf(fd_l, "%d", tmp);
                if (code != 1 || ^tmp === 1'bx || tmp < -128 || tmp > 127)
                    $fatal(1, "Invalid or missing llr at frame %0d sample %0d", f, t);
                llr[t] = tmp[7:0];
                code = $fscanf(fd_e, "%d", tmp);
                if (code != 1 || ^tmp === 1'bx || tmp < 0 || tmp > 1)
                    $fatal(1, "Invalid or missing expv at frame %0d sample %0d", f, t);
                expv[t] = tmp[0];
            end
            rst_n = 0; repeat (3) tick; rst_n = 1; tick;
            for (b = 0; b < NB; b = b + 1) begin                       // load 24 blocks, one per clock
                for (t = 0; t < Z; t = t + 1) ld_data[t*8 +: 8] = llr[b*Z + t];
                ld_blk = b; ld_en = 1; tick;
            end
            ld_en = 0; tick;
            start = 1; cycles = 0;
            while (!ready && cycles < 20000) begin tick; cycles = cycles + 1; end
            if (ready !== 1'b1) $fatal(1, "Timeout on frame %0d", f);
            last_cycles = cycles;
            errors = 0;
            for (b = 0; b < NB; b = b + 1) begin
                out_blk = b; tick;                                     // out_bits is registered: valid one clock later
                if (^out_bits === 1'bx) $fatal(1, "Unknown decoded bits at frame %0d block %0d", f, b);
                for (t = 0; t < Z; t = t + 1) if (out_bits[t] !== expv[b*Z + t]) errors = errors + 1;
            end
            start = 0; repeat (4) tick;
            $display("F %0d %0d %0d %0d", f, iters_used, converged, errors);
            if (iters_used !== ref_iters || converged !== ref_conv || errors !== ref_errors) begin
                $display("Mismatch frame %0d: expected iterations=%0d converged=%0d bit_errors=%0d",
                         f, ref_iters, ref_conv, ref_errors);
                mismatches = mismatches + 1;
            end
            tot_err = tot_err + errors; if (errors != 0) bad_frames = bad_frames + 1; tot_iters = tot_iters + iters_used;
        end
        $fclose(fd_l); $fclose(fd_e); $fclose(fd_m);
        $display("PERFORMANCE frames=%0d frame_errors=%0d bit_errors=%0d avg_iters=%0d.%02d last_frame_cycles=%0d", nf, bad_frames, tot_err, tot_iters / nf, (tot_iters * 100 / nf) % 100, last_cycles);
        if (mismatches != 0) $fatal(1, "%0d frame(s) differ from the reference model", mismatches);
        $display("PASS: all %0d frames match the reference model", nf);
        $finish;
    end
endmodule
