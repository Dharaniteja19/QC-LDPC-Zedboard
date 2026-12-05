// Shared min/submin and sign reduction; duplicate minima preserve exclusion semantics.
module check_node_unit #(
    parameter DWIDTH  = 8,        // signed fixed-point width of VTC/CTV values
    parameter MAX_DR  = 8,
    parameter ALPHA_SEL = 0      // 0: plain min-sum; 1: m - (m >> 2)
) (
    input  wire                          alpha_en,
    input  wire [MAX_DR*DWIDTH-1:0]      vtc_in,
    output reg  [MAX_DR*DWIDTH-1:0]      ctv_out
);

    localparam signed [DWIDTH-1:0] MAX_POS = {1'b0, {(DWIDTH-1){1'b1}}};

    reg  [DWIDTH-2:0] abs_val [0:MAX_DR-1]; // magnitude (unsigned, DWIDTH-1 bits)
    reg                sign_bit[0:MAX_DR-1];
    reg                global_xor;

    reg  [DWIDTH-2:0] min1_val, min2_val;
    integer          min1_idx;

    // Explicit pairwise records form a balanced 8-input reduction tree.
    // Explicit signals also keep Verilog-2005 simulators from treating
    // procedural unpacked-array indices as variable muxes.
    reg [DWIDTH-2:0] min01, sub01, min23, sub23;
    reg [DWIDTH-2:0] min45, sub45, min67, sub67;
    reg [DWIDTH-2:0] min03, sub03, min47, sub47;
    reg [3:0] idx01, idx23, idx45, idx67;
    reg [3:0] idx03, idx47;

    integer i;

    always @(*) begin
        // ABS block: split magnitude and sign, saturate-handle two's complement min
        global_xor = 1'b0;
        for (i = 0; i < MAX_DR; i = i + 1) begin
            sign_bit[i] = vtc_in[i*DWIDTH+DWIDTH-1];
            if (sign_bit[i] && (vtc_in[i*DWIDTH +: DWIDTH] == {1'b1, {(DWIDTH-1){1'b0}}}))
                abs_val[i] = {DWIDTH-1{1'b1}}; // saturate |most-negative| to MAX_POS magnitude
            else
                abs_val[i] = sign_bit[i] ? (~vtc_in[i*DWIDTH +: DWIDTH-1] + 1'b1) : vtc_in[i*DWIDTH +: DWIDTH-1];
            global_xor  = global_xor ^ sign_bit[i];
        end


        if (MAX_DR == 8) begin
            // Level 1: reduce four adjacent input pairs; left wins ties.
            if (abs_val[0] <= abs_val[1]) begin min01=abs_val[0]; sub01=abs_val[1]; idx01=0; end
            else begin min01=abs_val[1]; sub01=abs_val[0]; idx01=1; end
            if (abs_val[2] <= abs_val[3]) begin min23=abs_val[2]; sub23=abs_val[3]; idx23=2; end
            else begin min23=abs_val[3]; sub23=abs_val[2]; idx23=3; end
            if (abs_val[4] <= abs_val[5]) begin min45=abs_val[4]; sub45=abs_val[5]; idx45=4; end
            else begin min45=abs_val[5]; sub45=abs_val[4]; idx45=5; end
            if (abs_val[6] <= abs_val[7]) begin min67=abs_val[6]; sub67=abs_val[7]; idx67=6; end
            else begin min67=abs_val[7]; sub67=abs_val[6]; idx67=7; end


            if (min01 <= min23) begin
                min03=min01; idx03=idx01;
                if (sub01 <= min23) sub03=sub01; else sub03=min23;
            end else begin
                min03=min23; idx03=idx23;
                if (sub23 <= min01) sub03=sub23; else sub03=min01;
            end
            if (min45 <= min67) begin
                min47=min45; idx47=idx45;
                if (sub45 <= min67) sub47=sub45; else sub47=min67;
            end else begin
                min47=min67; idx47=idx67;
                if (sub67 <= min45) sub47=sub67; else sub47=min45;
            end

            // Level 3: final minimum and subminimum.
            if (min03 <= min47) begin
                min1_val=min03; min1_idx=idx03;
                if (sub03 <= min47) min2_val=sub03; else min2_val=min47;
            end else begin
                min1_val=min47; min1_idx=idx47;
                if (sub47 <= min03) min2_val=sub47; else min2_val=min03;
            end

        end else begin

            min1_val = {(DWIDTH-1){1'b1}};
            min1_idx = 0;
            for (i = 0; i < MAX_DR; i = i + 1) begin
                if (abs_val[i] < min1_val) begin
                    min1_val = abs_val[i];
                    min1_idx = i;
                end
            end

            min2_val = {(DWIDTH-1){1'b1}};
            for (i = 0; i < MAX_DR; i = i + 1) begin
                if ((i != min1_idx) && (abs_val[i] < min2_val))
                    min2_val = abs_val[i];
            end
        end



        if (alpha_en && ALPHA_SEL == 1) begin
            min1_val = min1_val - (min1_val >> 2);
            min2_val = min2_val - (min2_val >> 2);
        end
        // Sign insertion + output mux (min1 for all lanes except the argmin lane)
        for (i = 0; i < MAX_DR; i = i + 1) begin
            if (i == min1_idx)
                ctv_out[i*DWIDTH +: DWIDTH] = (global_xor ^ sign_bit[i]) ? -$signed({1'b0, min2_val}) : $signed({1'b0, min2_val});
            else
                ctv_out[i*DWIDTH +: DWIDTH] = (global_xor ^ sign_bit[i]) ? -$signed({1'b0, min1_val}) : $signed({1'b0, min1_val});
        end
    end

endmodule
