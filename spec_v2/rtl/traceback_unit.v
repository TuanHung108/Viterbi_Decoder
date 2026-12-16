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
