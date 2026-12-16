// Bộ giải mã nhận một khung 16 bit và trả về sáu bit thông tin cùng hai bit đuôi 00.
// T0 nhận khung, T37 báo kết quả. Trong lúc bận, khối bỏ qua yêu cầu mới.

module viterbi_top (
    input wire clk,
    input wire rstn,
    input wire viterbi_enable,
    input wire [15:0] input_data,
    output wire [7:0] output_data,
    output wire output_done
);
    // Tín hiệu điều khiển chung cho bốn khối xử lý.
    wire accept, load_pair, update_pm, wr_enable;
    wire init_trace, trace_en;
    wire [2:0] count;
    wire [1:0] phase;

    // Cặp mã đưa vào ACS.
    wire [1:0] pair;
    // Hai PM nguồn và PM được ACS chọn.
    wire [1:0] pm_a, pm_b, pm_min;
    // Quyết định của ACS ghi vào bộ nhớ.
    wire dec;
    // Các quyết định đọc ra để truy vết.
    wire [3:0] rd_data;

    frame_survivor_bank u_frame_survivor_bank (
        .clk(clk),
        .i_accept(accept),
        .i_frame_data(input_data),
        .i_count(count),
        .i_load_pair(load_pair),
        .i_wr_enable(wr_enable),
        .i_phase(phase),
        .i_dec(dec),
        .o_pair(pair),
        .o_rd_data(rd_data)
    );
    viterbi_controller u_controller (
        .clk(clk),
        .rstn(rstn),
        .i_start_enable(viterbi_enable),
        .o_count(count),
        .o_phase(phase),
        .o_accept(accept),
        .o_load_pair(load_pair),
        .o_update_pm(update_pm),
        .o_wr_enable(wr_enable),
        .o_init_trace(init_trace),
        .o_trace_en(trace_en),
        .o_output_done(output_done)
    );
    path_metric_bank u_metric_bank (
        .clk(clk),
        .i_update_pm(update_pm),
        .i_phase(phase),
        .i_pm_min(pm_min),
        .o_pm_a(pm_a),
        .o_pm_b(pm_b)
    );
    add_compare_select_unit u_acs (
        .i_count(count),
        .i_phase(phase),
        .i_pair(pair),
        .i_pm_a(pm_a),
        .i_pm_b(pm_b),
        .o_pm_min(pm_min),
        .o_dec(dec)
    );
    traceback_unit u_traceback (
        .clk(clk),
        .rstn(rstn),
        .i_count(count),
        .i_init_trace(init_trace),
        .i_trace_en(trace_en),
        .i_rd_data(rd_data),
        .o_data_out(output_data)
    );
endmodule
