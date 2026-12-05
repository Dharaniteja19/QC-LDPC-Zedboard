// VTC subtraction, inactive-lane padding, normalized CNU and APP update.
module lane_core #(
    parameter DW        = 8,
    parameter MAX_DR    = 8,
    parameter MSG_MAX   = 31,
    parameter ALPHA_SEL = 1
) (
    input wire signed [MAX_DR*(DW)-1:0] app_in,
    input wire signed [MAX_DR*(DW)-1:0] ctv_old,
    input  wire        [3:0]    row_weight,
    output reg signed [MAX_DR*(DW)-1:0] ctv_new_sat,
    output reg signed [MAX_DR*(DW)-1:0] app_new
);
    localparam signed [DW-1:0] PAD_VAL = {1'b0, {(DW-1){1'b1}}};
    localparam signed [DW:0]   SAT_MAX = {2'b00, {(DW-1){1'b1}}};
    localparam signed [DW:0]   SAT_MIN = -SAT_MAX;

    wire signed [DW-1:0] vtc_out [0:MAX_DR-1];
    reg  signed [DW-1:0] vtc_masked [0:MAX_DR-1];
    wire signed [DW-1:0] ctv_new [0:MAX_DR-1];
    reg  signed [DW:0]   sum_wide;
    integer i;
    wire [MAX_DR*DW-1:0] vtc_bus, masked_bus, ctv_bus;
    genvar lane;
    generate
        for (lane=0; lane<MAX_DR; lane=lane+1) begin : pack_lane
            assign vtc_out[lane] = vtc_bus[lane*DW +: DW];
            assign masked_bus[lane*DW +: DW] = vtc_masked[lane];
            assign ctv_new[lane] = ctv_bus[lane*DW +: DW];
        end
    endgenerate

    vtc_calc #(.DWIDTH(DW), .MAX_DR(MAX_DR), .SYMMETRIC(1)) vtc_blk (
        .app_in(app_in), .ctv_in(ctv_old), .vtc_out(vtc_bus));

    always @(*)
        for (i = 0; i < MAX_DR; i = i + 1)
            vtc_masked[i] = (i < row_weight) ? vtc_out[i] : PAD_VAL;

    check_node_unit #(.DWIDTH(DW), .MAX_DR(MAX_DR), .ALPHA_SEL(ALPHA_SEL)) cnu (
        .alpha_en(1'b1), .vtc_in(masked_bus), .ctv_out(ctv_bus));

    always @(*)
        for (i = 0; i < MAX_DR; i = i + 1) begin
            if (ctv_new[i] > MSG_MAX)       ctv_new_sat[(i)*(DW) +: (DW)] = MSG_MAX;
            else if (ctv_new[i] < -MSG_MAX) ctv_new_sat[(i)*(DW) +: (DW)] = -MSG_MAX;
            else                            ctv_new_sat[(i)*(DW) +: (DW)] = ctv_new[i];
            sum_wide = $signed({vtc_out[i][DW-1], vtc_out[i]}) +
                       $signed({ctv_new_sat[(i)*(DW) + (DW-1)], ctv_new_sat[(i)*(DW) +: (DW)]});
            // symmetric saturation from the top bits (same rule as vtc_calc)
            if (~sum_wide[DW] & sum_wide[DW-1])
                app_new[(i)*(DW) +: (DW)] = SAT_MAX[DW-1:0];
            else if (sum_wide[DW] & (~sum_wide[DW-1] | (sum_wide[DW-2:0] == {(DW-1){1'b0}})))
                app_new[(i)*(DW) +: (DW)] = SAT_MIN[DW-1:0];
            else
                app_new[(i)*(DW) +: (DW)] = sum_wide[DW-1:0];
        end
endmodule
