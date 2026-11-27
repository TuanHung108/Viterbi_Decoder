module survivor_memory_unit (
    input wire clk,
    input wire rstn,

    input wire i_valid,
    input wire i_sof,
    
    input wire i_dec_00,
    input wire i_dec_01,
    input wire i_dec_10,
    input wire i_dec_11,

    output wire o_bck_dec_00,
    output wire o_bck_dec_01,
    output wire o_bck_dec_10,
    output wire o_bck_dec_11,

    output reg o_memory_done
);

    // True Shift Register: 24-bit (chứa 6 bước, mỗi bước 4-bit)
    reg [23:0] sreg;
    reg [2:0] k;
    reg read_mode; // 0 = WRITE, 1 = READ

    wire [3:0] D = {i_dec_00, i_dec_01, i_dec_10, i_dec_11};

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            k             <= 3'd0;
            read_mode     <= 1'b0;
            o_memory_done <= 1'b0;
            sreg          <= 24'd0;
        end
        else begin
            o_memory_done <= 1'b0;

            if (!read_mode) begin   // PHA GHI
                if (i_valid) begin
                    if (i_sof) begin
                        k <= 3'd1;
                    end
                    else if (k == 3'd7) begin
                        k             <= 3'd0;
                        read_mode     <= 1'b1;
                        o_memory_done <= 1'b1;
                        // Dịch bước 7 vào sreg[23:20]
                        sreg <= {D, sreg[23:4]};
                    end
                    else begin
                        k <= k + 3'd1;
                        // Ở các bước 2..6: dịch D vào đầu cao
                        if (k >= 3'd2) begin
                            sreg <= {D, sreg[23:4]};
                        end
                    end
                end
            end
            else begin              // PHA ĐỌC (TRACEBACK)
                if (k == 3'd5) begin
                    k         <= 3'd0;
                    read_mode <= 1'b0;
                    sreg      <= 24'd0;
                end
                else begin
                    k    <= k + 3'd1;
                    // Mỗi chu kỳ đọc: chỉ việc dịch 4 bit sang phải!
                    sreg <= {sreg[19:0], 4'b0};
                end
            end
        end
    end

    // Ngõ ra đọc luôn luôn lấy trực tiếp từ 4 bit cao nhất sreg[23:20]!
    // BỎ HOÀN TOÀN TẤT CẢ CÁC BỘ MUX 6-TO-1 VÀ GIẢI MÃ ĐỊA CHỈ!
    assign o_bck_dec_00 = read_mode ? sreg[23] : 1'b0;
    assign o_bck_dec_01 = read_mode ? sreg[22] : 1'b0;
    assign o_bck_dec_10 = read_mode ? sreg[21] : 1'b0;
    assign o_bck_dec_11 = read_mode ? sreg[20] : 1'b0;

endmodule
