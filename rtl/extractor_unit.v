module extractor_unit (
    input wire clk,
    input wire rstn,

    input wire viterbi_enable,
    input wire [15:0] input_data,

    output wire [1:0] o_pair,
    output wire o_valid, 
    output wire o_sof
);

    reg [15:0] shift_reg;
    reg [3:0] count;
    reg busy;

    wire accept = viterbi_enable && ~busy && rstn;

    // Shift register: nạp 16-bit khi accept, dịch 2 bit mỗi chu kỳ clock
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            busy      <= 1'b0;
            count     <= 4'd0;
            shift_reg <= 16'd0;
        end
        else if (accept) begin
            busy      <= 1'b1;
            count     <= 4'd0;
            shift_reg <= input_data;
        end
        else if (busy) begin
            if (count < 4'd12) begin
                count     <= count + 1'b1;
                shift_reg <= {shift_reg[13:0], 2'b00};
            end
            else begin
                busy  <= 1'b0;
                count <= 4'd12;
            end
        end
    end

    // o_pair luôn luôn lấy trực tiếp 2 bit đầu của shift_reg
    // Thay thế hoàn toàn bộ Mux 8-to-1 cồng kềnh trước đây!
    assign o_valid = busy && (count < 4'd8);
    assign o_sof   = o_valid && (count == 4'd0);
    assign o_pair  = o_valid ? shift_reg[15:14] : 2'b00;

endmodule
