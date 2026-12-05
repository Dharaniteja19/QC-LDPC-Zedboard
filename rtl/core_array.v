// Flattened array layout: lane k, core g occupy [(k*Z + g)*DW +: DW].
module core_array #(
    parameter DW        = 8,
    parameter Z         = 27,
    parameter MAX_DR    = 8,
    parameter MSG_MAX   = 31,
    parameter ALPHA_SEL = 1
) (
    input  wire [MAX_DR*Z*DW-1:0] app_flat,
    input  wire [MAX_DR*Z*DW-1:0] ctv_old_flat,
    input  wire [3:0]             row_weight,
    output wire [MAX_DR*Z*DW-1:0] ctv_new_flat,  // clamped new CTV
    output wire [MAX_DR*Z*DW-1:0] app_new_flat
);
    genvar g, k;
    generate
        for (g = 0; g < Z; g = g + 1) begin : core
            wire [MAX_DR*DW-1:0] a, c, cn, an;
            for (k = 0; k < MAX_DR; k = k + 1) begin : lane
                assign a[k*DW +: DW] = app_flat[(k*Z + g)*DW +: DW];
                assign c[k*DW +: DW] = ctv_old_flat[(k*Z + g)*DW +: DW];
                assign ctv_new_flat[(k*Z + g)*DW +: DW] = cn[k*DW +: DW];
                assign app_new_flat[(k*Z + g)*DW +: DW] = an[k*DW +: DW];
            end
            lane_core #(.DW(DW), .MAX_DR(MAX_DR), .MSG_MAX(MSG_MAX), .ALPHA_SEL(ALPHA_SEL)) u (
                .app_in(a), .ctv_old(c), .row_weight(row_weight),
                .ctv_new_sat(cn), .app_new(an));
        end
    endgenerate
endmodule
