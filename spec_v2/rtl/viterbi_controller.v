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

    // coverage off -item e 1 -fecexprrow 3
    wire last_pm = (o_count == 3'd7) && (o_phase == 2'd0);
    
    assign o_accept = rstn && (state == IDLE) && i_start_enable;
    
    // coverage off -item e 1 -fecexprrow 5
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

                // coverage off bs
                default: state <= IDLE;
                //coverage on bs
            endcase
        end
    end
endmodule
