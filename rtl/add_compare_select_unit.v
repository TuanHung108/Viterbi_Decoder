module add_compare_select_unit (
    input wire clk,

    input wire i_valid,
    input wire i_sof,

    input wire [1:0] i_bm00,
    input wire [1:0] i_bm01,
    input wire [1:0] i_bm10,
    input wire [1:0] i_bm11,

    output wire o_dec_00,
    output wire o_dec_01,
    output wire o_dec_10,
    output wire o_dec_11,

    output wire o_valid,
    output wire o_sof,
    output wire [1:0] o_slt_node
);
    localparam PM_W = 5;

    reg [PM_W-1:0] pm00, pm01, pm10, pm11;

    // Init_ctrl
    reg i_sof_d;
    wire force_zero = i_sof | i_sof_d;
    wire [PM_W-1:0] a_eff = i_sof ? {PM_W{1'b0}} : pm00;

    // 1. Tinh cac ung vien Path Metric truc tiep bang phep cong khong dau 5-bit
    // State 00: den tu 00 (kem bm00) hoac tu 01 (kem bm11)
    wire [PM_W-1:0] cand00_0 = a_eff + i_bm00;
    wire [PM_W-1:0] cand00_1 = pm01  + i_bm11;

    // State 10: den tu 00 (kem bm11) hoac tu 01 (kem bm00)
    wire [PM_W-1:0] cand10_0 = a_eff + i_bm11;
    wire [PM_W-1:0] cand10_1 = pm01  + i_bm00;

    // State 01: den tu 10 (kem bm10) hoac tu 11 (kem bm01)
    wire [PM_W-1:0] cand01_0 = pm10 + i_bm10;
    wire [PM_W-1:0] cand01_1 = pm11 + i_bm01;

    // State 11: den tu 10 (kem bm01) hoac tu 11 (kem bm10)
    wire [PM_W-1:0] cand11_0 = pm10 + i_bm01;
    wire [PM_W-1:0] cand11_1 = pm11 + i_bm10;

    // 2. So sanh: dec = 1 khi nhanh 1 tot hon nhanh 0 (cand_1 < cand_0)
    // Dùng tie-breaker (>): dec = 1 khi cand_0 > cand_1
    wire cmp_00 = (cand00_0 > cand00_1);
    wire cmp_10 = (cand10_0 > cand10_1);
    wire cmp_01 = (cand01_0 > cand01_1);
    wire cmp_11 = (cand11_0 > cand11_1);

    assign o_dec_00 = force_zero ? 1'b0 : cmp_00;
    assign o_dec_10 = force_zero ? 1'b0 : cmp_10;
    assign o_dec_01 = force_zero ? 1'b0 : cmp_01;
    assign o_dec_11 = force_zero ? 1'b0 : cmp_11;

    // 3. Chon next Path Metric truc tiep tu cac ung vien da tinh (khong ton them bo cong)
    wire [PM_W-1:0] pm00_next = o_dec_00 ? cand00_1 : cand00_0;
    wire [PM_W-1:0] pm10_next = o_dec_10 ? cand10_1 : cand10_0;
    wire [PM_W-1:0] pm01_next = o_dec_01 ? cand01_1 : cand01_0;
    wire [PM_W-1:0] pm11_next = o_dec_11 ? cand11_1 : cand11_0;

    always @(posedge clk) begin
        if (i_valid) begin
            pm00 <= pm00_next;
            pm01 <= pm01_next;
            pm10 <= pm10_next;
            pm11 <= pm11_next;

            i_sof_d <= i_sof;
        end
    end

    // Min Finder: tim state co PM nho nhat
    wire [1:0] winner_00_10 = (pm00 <= pm10) ? 2'b00 : 2'b10;
    wire [1:0] winner_01_11 = (pm01 <= pm11) ? 2'b01 : 2'b11;
    
    wire [PM_W-1:0] min_pm_00_10 = (pm00 <= pm10) ? pm00 : pm10;
    wire [PM_W-1:0] min_pm_01_11 = (pm01 <= pm11) ? pm01 : pm11;
    assign o_slt_node = (min_pm_00_10 <= min_pm_01_11) ? winner_00_10 : winner_01_11;

    assign o_valid = i_valid;
    assign o_sof   = i_sof;

endmodule
