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

// Dùng chung các thanh ghi để lưu cặp mã chưa xử lý và quyết định đã tính.
// Cặp mã tiếp theo phải được đọc trước khi các bit tương ứng bị ghi đè.

module frame_survivor_bank (
    input  wire        clk,
    input  wire        i_accept,
    input  wire [15:0] i_frame_data,
    input  wire [2:0]  i_count,
    input  wire        i_load_pair,
    input  wire        i_wr_enable,
    input  wire [1:0]  i_phase,
    input  wire        i_dec,
    output reg  [1:0]  o_pair,
    output reg  [3:0]  o_rd_data
);

    reg [5:0] mem_00, mem_01;
    reg [3:0] mem_10, mem_11;

    // Lưu 14 bit còn lại của khung vào các thanh ghi dùng chung.
    // Cặp đầu đi thẳng vào o_pair. Chưa cần ghi mem_10.
    // Các bit còn lại sẽ được ghi đủ trước khi truy vết.
    always @(posedge clk) begin
        if (i_accept) begin
            mem_00 <= {i_frame_data[11], i_frame_data[9], i_frame_data[7],
                       i_frame_data[5], i_frame_data[3], i_frame_data[1]};
            mem_01 <= {i_frame_data[10], i_frame_data[8], i_frame_data[6],
                       i_frame_data[4], i_frame_data[2], i_frame_data[0]};
            mem_11[3:2] <= i_frame_data[13:12];
        end else if (i_wr_enable) begin
            // Từ bước 3, lần lượt ghi theo thứ tự trạng thái 00, 10, 01, 11.
            case (i_phase)
                2'd0: mem_00 <= {mem_00[4:0], i_dec};
                // Hai bước cuối không cần lưu quyết định của trạng thái 10 và 11.
                2'd1: if (i_count < 3'd6) mem_10 <= {mem_10[2:0], i_dec};
                2'd2: mem_01 <= {mem_01[4:0], i_dec};
                2'd3: if (i_count < 3'd6) mem_11 <= {mem_11[2:0], i_dec};
            endcase
        end
    end

    // Nhận cặp đầu khi i_accept lên 1. Nạp cặp tiếp theo ở pha 3.
    // Sau khi dịch ở pha 0 và 2, cặp kế tiếp nằm ở đầu mem_00 và mem_01.
    always @(posedge clk) begin
        if (i_accept) begin
            o_pair <= i_frame_data[15:14];
        end else if (i_load_pair) begin
            // i_count vẫn chỉ bước hiện tại khi đọc cặp kế tiếp.
            if (i_count == 3'd0)
                o_pair <= mem_11[3:2];
            else
                o_pair <= {mem_00[5], mem_01[5]};
        end
    end

    // Đọc đủ bốn quyết định ở bước 3–6, hai ở bước 7 và một ở bước 8.
    // mem_00 dịch 6 lần, mem_01 dịch 5 lần, mem_10/11 dịch 4 lần.
    // Vì vậy chỉ số đọc khác nhau giữa các dãy.
    always @(*) begin
        case (i_count)
            3'd7: o_rd_data = {mem_00[0], 3'b000};
            3'd6: o_rd_data = {mem_00[1], mem_01[0], 2'b00};
            3'd5: o_rd_data = {mem_00[2], mem_01[1], mem_10[0], mem_11[0]};
            3'd4: o_rd_data = {mem_00[3], mem_01[2], mem_10[1], mem_11[1]};
            3'd3: o_rd_data = {mem_00[4], mem_01[3], mem_10[2], mem_11[2]};
            3'd2: o_rd_data = {mem_00[5], mem_01[4], mem_10[3], mem_11[3]};
            default: o_rd_data = 4'b0000; // Hai bước đầu luôn chọn nhánh A.
        endcase
    end

endmodule

// Khối điều khiển lần lượt tính PM trong 29 chu kỳ và truy vết trong 8 chu kỳ.
// Chỉ nhận khung ở IDLE. Tín hiệu o_output_done lên 1 trong một chu kỳ.

module viterbi_controller (
    input wire clk,
    input wire rstn,
    input wire i_start_enable,
    output reg [2:0] o_count,
    output reg [1:0] o_phase,
    output wire o_accept,
    output wire o_load_pair,
    output wire o_update_pm,
    output wire o_wr_enable,
    output wire o_init_trace,
    output wire o_trace_en,
    output reg o_output_done
);
    localparam [1:0] IDLE      = 2'd0,
                     CAL_PM    = 2'd1,
                     TRACEBACK = 2'd2;
    reg [1:0] state;

    // Bước 8 chỉ cần quyết định của trạng thái 00 ở pha 0.
    wire last_pm = (o_count == 3'd7) && (o_phase == 2'd0);
    assign o_accept = rstn && (state == IDLE) && i_start_enable;
    assign o_load_pair = (state == CAL_PM) && (o_phase == 2'd3) && (o_count != 3'd7);
    assign o_update_pm = (state == CAL_PM);
    assign o_wr_enable = (state == CAL_PM) && (o_count >= 3'd2);
    assign o_init_trace = (state == CAL_PM) && last_pm;
    assign o_trace_en = (state == TRACEBACK);

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            state <= IDLE;
            o_count <= 3'd0;
            o_phase <= 2'd0;
            o_output_done <= 1'b0;
        end else begin
            o_output_done <= 1'b0;
            case (state)
                IDLE: begin
                    if (i_start_enable) begin
                        o_count <= 3'd0;
                        o_phase <= 2'd0;
                        state <= CAL_PM;
                    end
                end
                CAL_PM: begin
                    if (last_pm) begin
                        // Ghi quyết định cuối và khởi tạo truy vết từ trạng thái 00.
                        state <= TRACEBACK;
                    end else if (o_phase == 2'd3) begin
                        o_phase <= 2'd0;
                        o_count <= o_count + 3'd1;
                    end else begin
                        o_phase <= o_phase + 2'd1;
                    end
                end
                TRACEBACK: begin
                    if (o_count == 3'd0) begin
                        o_output_done <= 1'b1;
                        state <= IDLE;
                    end else begin
                        o_count <= o_count - 3'd1;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule

// Luân chuyển PM qua bốn thanh ghi và một thanh ghi tạm.
// M là PM của bước trước, N là PM đang tính.

module path_metric_bank (
    input  wire       clk,
    input  wire       i_update_pm,
    input  wire [1:0] i_phase,
    input  wire [1:0] i_pm_min,
    output reg  [1:0] o_pm_a,
    output reg  [1:0] o_pm_b
);

    reg [1:0] pm_c;
    reg [1:0] pm_d;
    reg [1:0] pm_temp;

    always @(posedge clk) begin
        if (i_update_pm) begin
            if (!i_phase[0]) begin
                // Ở pha 0 và 2, giữ tạm PM nhỏ nhất để dùng ở pha sau.
                pm_temp <= i_pm_min;
            end else begin
                o_pm_a <= pm_c;
                pm_d <= i_pm_min;

                if (i_phase[1]) begin
                    // Sau pha 3, A=N00, B=N01, C=N10, D=N11.
                    o_pm_b <= pm_temp;
                    pm_c <= pm_d;
                end else begin
                    // Sau pha 1, A=M10, B=M11, C=N00, D=N10.
                    o_pm_b <= pm_d;
                    pm_c <= pm_temp;
                end
            end
        end
    end

endmodule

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

// Truy vết từ trạng thái 00, đi từ bước 8 về bước 1.
// Hai bước đuôi chỉ cập nhật trạng thái, sáu bước sau mới dịch dữ liệu.

module traceback_unit (
    input wire clk,
    input wire rstn,
    input wire [2:0] i_count,
    input wire i_init_trace,
    input wire i_trace_en,
    input wire [3:0] i_rd_data,
    output wire [7:0] o_data_out
);
    reg [1:0] cur;
    reg [5:0] sh;
    reg d;
    always @(*) begin
        case (cur)
            2'b00: d = i_rd_data[3];
            2'b01: d = i_rd_data[2];
            2'b10: d = i_rd_data[1];
            2'b11: d = i_rd_data[0];
            default: d = 1'b0;
        endcase
    end

    wire bit_in = cur[1];
    wire [1:0] next_node = {cur[0], d};

    always @(posedge clk) begin
        if (i_init_trace)
            cur <= 2'b00;
        else if (i_trace_en)
            cur <= next_node;
    end

    always @(posedge clk or negedge rstn) begin
        if (!rstn)
            sh <= 6'b0;
        else if (i_trace_en && (i_count < 3'd6))
            sh <= {bit_in, sh[5:1]};
    end

    assign o_data_out = {sh, 2'b00};
endmodule
