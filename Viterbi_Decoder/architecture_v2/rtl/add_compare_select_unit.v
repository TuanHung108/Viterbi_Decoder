// Tính khoảng cách Hamming, cộng với PM nguồn rồi giới hạn tổng ở 3.
// Khi hai tổng bằng nhau, chọn nhánh A.

module add_compare_select_unit (
    input wire [2:0] i_count,
    input wire [1:0] i_phase,
    input wire [1:0] i_pair,
    input wire [1:0] i_pm_a,
    input wire [1:0] i_pm_b,
    output wire [1:0] o_pm_min,
    output wire o_dec
);
    // Trạng thái đích là {u,p}. Hai trạng thái nguồn là {p,0} và {p,1}.
    wire u = i_phase[0];
    wire p = i_phase[1];
    wire err_g111 = i_pair[1] ^ u ^ p;
    wire err_g101 = i_pair[0] ^ u;

    // BM_A và BM_B là khoảng cách Hamming, tổng bằng 2.
    wire bm_one = err_g111 ^ err_g101;
    wire [1:0] bm_a = {err_g111 & err_g101, bm_one};
    wire [1:0] bm_b = {~err_g111 & ~err_g101, bm_one};

    wire first_pair = (i_count == 3'd0);
    wire force_dec0 = (i_count < 3'd2);
    wire [1:0] pm_a_init = first_pair ? 2'b00 : i_pm_a;

    // Giữ đủ ba bit của tổng để phát hiện trường hợp vượt 3.
    wire [2:0] sum_a = {1'b0, pm_a_init} + {1'b0, bm_a};
    wire [2:0] sum_b = {1'b0, i_pm_b} + {1'b0, bm_b};
    wire [1:0] pm_sum_a = sum_a[2] ? 2'b11 : sum_a[1:0];
    wire [1:0] pm_sum_b = sum_b[2] ? 2'b11 : sum_b[1:0];

    wire cmp_pm = pm_sum_a > pm_sum_b;
    assign o_dec = !force_dec0 & cmp_pm;
    assign o_pm_min = o_dec ? pm_sum_b : pm_sum_a;
endmodule
