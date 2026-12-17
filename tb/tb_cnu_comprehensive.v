`timescale 1ns/1ps
module tb_cnu_comprehensive;
    // Test multiple parameter configurations: (DWIDTH=8, ALPHA_SEL=0), (DWIDTH=8, ALPHA_SEL=1), (DWIDTH=6, ALPHA_SEL=1)
    reg  signed [7:0] v8 [0:7];
    wire signed [7:0] c8_a0 [0:7], c8_a1 [0:7];
    check_node_unit #(.DWIDTH(8), .MAX_DR(8), .ALPHA_SEL(0)) u_dw8_a0 (.alpha_en(1'b1), .vtc_in({v8[7], v8[6], v8[5], v8[4], v8[3], v8[2], v8[1], v8[0]}), .ctv_out({c8_a0[7], c8_a0[6], c8_a0[5], c8_a0[4], c8_a0[3], c8_a0[2], c8_a0[1], c8_a0[0]}));
    check_node_unit #(.DWIDTH(8), .MAX_DR(8), .ALPHA_SEL(1)) u_dw8_a1 (.alpha_en(1'b1), .vtc_in({v8[7], v8[6], v8[5], v8[4], v8[3], v8[2], v8[1], v8[0]}), .ctv_out({c8_a1[7], c8_a1[6], c8_a1[5], c8_a1[4], c8_a1[3], c8_a1[2], c8_a1[1], c8_a1[0]}));

    reg  signed [5:0] v6 [0:7];
    wire signed [5:0] c6_a1 [0:7];
    check_node_unit #(.DWIDTH(6), .MAX_DR(8), .ALPHA_SEL(1)) u_dw6_a1 (.alpha_en(1'b1), .vtc_in({v6[7], v6[6], v6[5], v6[4], v6[3], v6[2], v6[1], v6[0]}), .ctv_out({c6_a1[7], c6_a1[6], c6_a1[5], c6_a1[4], c6_a1[3], c6_a1[2], c6_a1[1], c6_a1[0]}));

    integer errors, tests, i;

    task check8(input integer idx, input signed [7:0] exp0, input signed [7:0] exp1);
        begin
            tests = tests + 1;
            if (c8_a0[idx] !== exp0) begin
                errors = errors + 1;
                $display("FAIL dw8_a0 lane=%0d got=%0d exp=%0d", idx, c8_a0[idx], exp0);
            end
            if (c8_a1[idx] !== exp1) begin
                errors = errors + 1;
                $display("FAIL dw8_a1 lane=%0d got=%0d exp=%0d", idx, c8_a1[idx], exp1);
            end
        end
    endtask

    initial begin
        errors = 0; tests = 0;

        // 1. All positive, distinct values -> min1=1 (lane 0), min2=2 (lane 1)
        v8[0]=1; v8[1]=2; v8[2]=3; v8[3]=4; v8[4]=5; v8[5]=6; v8[6]=7; v8[7]=8;
        #1;
        check8(0, 2, 2); // 2 - (2>>2)=2
        for (i = 1; i < 8; i = i + 1) check8(i, 1, 1); // 1 - (1>>2)=1

        // 2. All negative, distinct values -> min1=4 (lane 7), min2=8 (lane 6), 7 others -> -4, lane 7 -> -8
        v8[0]=-20; v8[1]=-16; v8[2]=-12; v8[3]=-10; v8[4]=-9; v8[5]=-8; v8[6]=-8; v8[7]=-4;
        #1;
        // global_xor = 0 (8 negatives), each lane negates -> negative output
        check8(7, -8, -6); // 8 - 2 = 6
        for (i = 0; i < 7; i = i + 1) check8(i, -4, -3); // 4 - 1 = 3

        // 3. Equal minima (tie): two lanes at min1=4 -> all lanes get 4 (and 0.75*4=3)
        v8[0]=4; v8[1]=-4; v8[2]=12; v8[3]=16; v8[4]=20; v8[5]=24; v8[6]=28; v8[7]=32;
        #1;
        // global_xor = 1 (one negative). Lane 1 has sign 1 -> out sign 0 (+). Others -> (-)
        check8(0, -4, -3);
        check8(1,  4,  3);
        for (i = 2; i < 8; i = i + 1) check8(i, -4, -3);

        // 4. Zero input in one lane -> min1=0, min2=12
        v8[0]=0; v8[1]=12; v8[2]=-16; v8[3]=20; v8[4]=24; v8[5]=28; v8[6]=32; v8[7]=36;
        #1;
        check8(0, -12, -9); // global_xor=1, lane0 sign=0 -> negative
        for (i = 1; i < 8; i = i + 1) check8(i, 0, 0);

        // 5. Boundary representable values (+127 and -127)
        v8[0]=127; v8[1]=-127; v8[2]=100; v8[3]=-100; v8[4]=80; v8[5]=-80; v8[6]=40; v8[7]=-20;
        #1;
        // min1=20 (lane 7, sign=1), min2=40 (lane 6, sign=0); global_xor = 0 (4 negatives)
        check8(7, -40, -30);
        check8(6,  20,  15);
        check8(0,  20,  15);
        check8(1, -20, -15);

        // 6. DWIDTH=6 parameter check (+31/-31)
        v6[0]=6'sd12; v6[1]=-6'sd8; v6[2]=6'sd20; v6[3]=6'sd31; v6[4]=-6'sd31; v6[5]=6'sd16; v6[6]=6'sd24; v6[7]=6'sd28;
        #1;
        tests = tests + 1;
        // min1=8 (lane 1, sign=1), min2=12 (lane 0, sign=0), global_xor=0 (2 neg)
        // lane 1: sign=0^1=1 -> -(12 - 3) = -9; lane 0: sign=0^0=0 -> +(8 - 2) = +6
        if (c6_a1[1] !== -6'sd9 || c6_a1[0] !== 6'sd6) begin
            errors = errors + 1;
            $display("FAIL dw6_a1 c6[0]=%0d c6[1]=%0d", c6_a1[0], c6_a1[1]);
        end

        if (errors == 0)
            $display("PASS: tb_cnu_comprehensive all %0d checks passed!", tests);
        else
            $fatal(1, "FAIL: tb_cnu_comprehensive %0d errors", errors);
        $finish;
    end
endmodule
