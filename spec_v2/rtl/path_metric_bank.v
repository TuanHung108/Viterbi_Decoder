// Luân chuyển PM qua bốn thanh ghi và một thanh ghi tạm.
// M là PM của bước trước, N là PM đang tính.

module path_metric_bank (
    input wire clk,
    input wire i_update_pm,
    input wire [1:0] i_phase,
    input wire [1:0] i_pm_min,
    output reg [1:0] o_pm_a,
    output reg [1:0] o_pm_b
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
