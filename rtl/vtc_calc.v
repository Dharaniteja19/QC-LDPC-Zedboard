// vtc_calc module.
module vtc_calc #(
    parameter DWIDTH = 8,
    parameter MAX_DR = 8,
    parameter SYMMETRIC = 0 // 0: full signed range; 1: +/- positive limit
) (
    input  wire [MAX_DR*DWIDTH-1:0] app_in,
    input  wire [MAX_DR*DWIDTH-1:0] ctv_in,
    output reg  [MAX_DR*DWIDTH-1:0] vtc_out
);

    localparam signed [DWIDTH:0] SAT_MAX = {1'b0, {(DWIDTH-1){1'b1}}};
    localparam signed [DWIDTH:0] SAT_MIN = SYMMETRIC ? -SAT_MAX : -(SAT_MAX + 1);

    integer i;
    reg signed [DWIDTH:0] diff_wide; // one extra bit to catch overflow before saturating

    always @(*) begin
        for (i = 0; i < MAX_DR; i = i + 1) begin
            diff_wide = $signed({app_in[i*DWIDTH+DWIDTH-1], app_in[i*DWIDTH +: DWIDTH]}) - $signed({ctv_in[i*DWIDTH+DWIDTH-1], ctv_in[i*DWIDTH +: DWIDTH]});
            if (diff_wide > SAT_MAX)
                vtc_out[i*DWIDTH +: DWIDTH] = SAT_MAX[DWIDTH-1:0];
            else if (diff_wide < SAT_MIN)
                vtc_out[i*DWIDTH +: DWIDTH] = SAT_MIN[DWIDTH-1:0];
            else
                vtc_out[i*DWIDTH +: DWIDTH] = diff_wide[DWIDTH-1:0];
        end
    end

endmodule
