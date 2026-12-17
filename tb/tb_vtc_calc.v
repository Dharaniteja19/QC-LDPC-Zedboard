`timescale 1ns/1ps

module tb_vtc_calc;

    localparam DWIDTH = 8;
    localparam MAX_DR = 8;
    localparam signed [DWIDTH-1:0] MAXV = {1'b0, {(DWIDTH-1){1'b1}}}; //  127
    localparam signed [DWIDTH-1:0] MINV = {1'b1, {(DWIDTH-1){1'b0}}}; // -128

    reg  signed [DWIDTH-1:0] app_in [0:MAX_DR-1];
    reg  signed [DWIDTH-1:0] ctv_in [0:MAX_DR-1];
    wire signed [DWIDTH-1:0] vtc_out[0:MAX_DR-1];
    reg  signed [DWIDTH-1:0] ref_out[0:MAX_DR-1];

    integer i, t, errors, tests;
    integer diff;

    vtc_calc #(.DWIDTH(DWIDTH), .MAX_DR(MAX_DR), .SYMMETRIC(1)) dut (
        .app_in({app_in[7], app_in[6], app_in[5], app_in[4], app_in[3], app_in[2], app_in[1], app_in[0]}),
        .ctv_in({ctv_in[7], ctv_in[6], ctv_in[5], ctv_in[4], ctv_in[3], ctv_in[2], ctv_in[1], ctv_in[0]}),
        .vtc_out({vtc_out[7], vtc_out[6], vtc_out[5], vtc_out[4], vtc_out[3], vtc_out[2], vtc_out[1], vtc_out[0]})
    );

    task compute_reference;
        integer n;
        begin
            for (n = 0; n < MAX_DR; n = n + 1) begin
                diff = app_in[n] - ctv_in[n]; // plain 32-bit Verilog integer math, no wraparound
                if (diff > MAXV) ref_out[n] = MAXV;
                else if (diff < -MAXV) ref_out[n] = -MAXV;
                else ref_out[n] = diff[DWIDTH-1:0];
            end
        end
    endtask

    task run_case(input integer verbose);
        integer n;
        begin
            tests = tests + 1;
            #1;
            compute_reference;
            #1;
            for (n = 0; n < MAX_DR; n = n + 1) begin
                if (vtc_out[n] !== ref_out[n]) begin
                    errors = errors + 1;
                    $display("MISMATCH test=%0d lane=%0d app=%0d ctv=%0d dut=%0d ref=%0d",
                              tests, n, app_in[n], ctv_in[n], vtc_out[n], ref_out[n]);
                end
            end
            if (verbose) begin
                $write("  app:"); for (n=0;n<MAX_DR;n=n+1) $write(" %0d", app_in[n]);
                $write(" | ctv:"); for (n=0;n<MAX_DR;n=n+1) $write(" %0d", ctv_in[n]);
                $write(" | vtc:"); for (n=0;n<MAX_DR;n=n+1) $write(" %0d", vtc_out[n]);
                $display("");
            end
        end
    endtask

    initial begin
        errors = 0; tests = 0;

        // Directed: normal in-range subtraction
        for (i=0;i<8;i=i+1) begin app_in[i] = 10 + i; ctv_in[i] = -5 + i; end
        run_case(1);

        // Directed: saturate positive (app=127, ctv=-128 -> would be 255, clamp to 127)
        for (i=0;i<8;i=i+1) begin app_in[i] = MAXV; ctv_in[i] = MINV; end
        run_case(1);

        // Directed: saturate negative (app=-128, ctv=127 -> would be -255, clamp to -127, symmetric)
        for (i=0;i<8;i=i+1) begin app_in[i] = MINV; ctv_in[i] = MAXV; end
        run_case(1);

        // Directed: all zeros
        for (i=0;i<8;i=i+1) begin app_in[i] = 0; ctv_in[i] = 0; end
        run_case(1);

        // Random regression, 1000 cases across the full signed range
        for (t = 0; t < 1000; t = t + 1) begin
            for (i = 0; i < 8; i = i + 1) begin
                app_in[i] = $random % 128;
                ctv_in[i] = $random % 128;
            end
            run_case(0);
        end

        if (errors == 0)
            $display("\nPASS: all %0d tests matched the reference model.", tests);
        else
            $display("\nFAIL: %0d/%0d tests had mismatches.", errors, tests);

        $finish;
    end

endmodule
