`timescale 1ns/1ps

module tb_top;

    viterbi_tb_if tb();

    logic [31:0] testcase;
    string data_dir;

    int checks = 0;
    int frames = 0;

    // TC02 và TC09 đếm chu kỳ từ T0, khi DUT nhận khung.
    int age = 0;
    logic [15:0] ref_frame;

    viterbi_top dut (
        .clk(tb.clk),
        .rstn(tb.rstn),
        .viterbi_enable(tb.viterbi_enable),
        .input_data(tb.input_data),
        .output_data(tb.output_data),
        .output_done(tb.output_done)
    );

    // Clock 200 MHz, chu kỳ 5 ns.
    always #2.5 tb.clk = ~tb.clk;

    // Dừng ở lỗi đầu tiên để xác định khung và chu kỳ xảy ra lỗi.
    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok) begin
            if (testcase == "TC02" || testcase == "TC09") begin
                $display("Đã xong %0d khung | T%0d | vào=%04h | count=%b | phase=%b | ra=%h | done=%b",
                         frames, age, ref_frame, dut.count, dut.phase, tb.output_data, tb.output_done);
            end

            $fatal(1, "[FAIL] %s | %0t | Lần kiểm tra %0d | %s",
                   testcase, $time, checks, message);
        end
    endtask

    `include "reference.sv"
    `include "check_cycle.sv"
    `include "waveform_io.sv"

    `include "TC01_input_file.sv"
    `include "TC02_protocol.sv"
    `include "TC03_top_waveform.sv"
    `include "TC09_default_paths.sv"

    initial begin
        $timeformat(-9, 1, " ns", 0);

        tb.clk = 0;
        tb.rstn = 1;
        tb.viterbi_enable = 0;
        tb.input_data = 16'h0000;

        // Khi chạy trực tiếp từ sim/, mặc định chọn TC01 và đọc dữ liệu từ ../data.
        if (!$value$plusargs("TEST=%s", testcase))
            testcase = "TC01";

        if (!$value$plusargs("DATA_DIR=%s", data_dir))
            data_dir = "../data";

        // TC01 tự reset. TC03 lấy rstn từ từng dòng của bảng waveform.
        if (testcase == "TC02" || testcase == "TC09")
            reset_top();

        case (testcase)
            "TC01": test_input_file();
            "TC02": test_protocol();
            "TC03": test_waveform();
            "TC09": test_default_paths();

            default: $fatal(1, "[FAIL] Không có testcase %s trong tb_top", testcase);
        endcase

        $display("[DUT] %s | %0d phép kiểm tra đúng | %0d khung hoàn thành",
                 testcase, checks, frames);
        $finish;
    end

    // Dừng mô phỏng nếu testcase chưa hoàn thành sau 2 ms.
    initial begin
        #2_000_000;
        $fatal(1, "[FAIL] %s | Quá thời gian chờ kết quả của khối Top", testcase);
    end

endmodule
