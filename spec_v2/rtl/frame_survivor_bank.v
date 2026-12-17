// Dùng chung các thanh ghi để lưu cặp mã chưa xử lý và quyết định đã tính.
// Cặp mã tiếp theo phải được đọc trước khi các bit tương ứng bị ghi đè.

module frame_survivor_bank (
    input  wire clk,
    input  wire i_accept,
    input  wire [15:0] i_frame_data,
    input  wire [2:0] i_count,
    input  wire i_load_pair,
    input  wire i_wr_enable,
    input  wire [1:0] i_phase,
    input  wire i_dec,
    output reg [1:0] o_pair,
    output reg [3:0] o_rd_data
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
            
            // coverage off -item b 1 -allfals
            case (i_phase)
                2'd0: mem_00 <= {mem_00[4:0], i_dec};
                // Hai bước cuối không cần lưu quyết định của trạng thái 10 và 11.
                2'd1: if (i_count < 3'd6) mem_10 <= {mem_10[2:0], i_dec};
                2'd2: mem_01 <= {mem_01[4:0], i_dec};
                default: if (i_count < 3'd6) mem_11 <= {mem_11[2:0], i_dec};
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
