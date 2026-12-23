`timescale 1ns/1ps

module tb_traceback;
    int checks = 0;

    logic        clk;
    logic        rstn;
    logic [2:0]  i_count;
    logic        i_init_trace;
    logic        i_trace_en;
    logic [3:0]  i_rd_data;
    wire  [7:0]  o_data_out;

    traceback_unit dut (
        .clk          (clk),
        .rstn         (rstn),
        .i_count      (i_count),
        .i_init_trace (i_init_trace),
        .i_trace_en   (i_trace_en),
        .i_rd_data    (i_rd_data),
        .o_data_out   (o_data_out)
    );

    always #2.5 clk = ~clk;

    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok)
            $fatal(1, "[FAIL] TC08 | %0t | %s", $time, message);
    endtask

    `include "waveform_io.sv"

    // Kiểm tra trạng thái truy vết, bit khôi phục và dữ liệu đầu ra.
    task automatic test_waveform();
        int fd, cycle, fields;
        reg [8*128-1:0] line;
        string extra;

        logic        wave_rstn;
        logic [2:0]  count;
        logic        init_trace;
        logic        trace_en;
        logic [3:0]  rd_data;

        logic [7:0]  golden_data;
        logic [1:0]  golden_cur;
        logic [5:0]  golden_sh;
        logic        golden_d;
        logic        golden_bit_in;
        logic [1:0]  golden_next_node;

        open_wave("traceback_unit", fd);

        for (int step = -2; step <= 38; step++) begin
            // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
            if ($fgets(line, fd) == 0)
                $fatal(1, "[FAIL] TC08 | Thiếu dữ liệu tại T%0d", step);

            fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %b %b %b %s",
                             cycle, wave_rstn, count, init_trace, trace_en, rd_data, golden_data,
                             golden_cur, golden_sh, golden_d, golden_bit_in, golden_next_node,
                             extra);

            check(fields == 12 && cycle == step,
                  $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

            // Đặt giá trị ban đầu trước cạnh lên đầu tiên.
            if (step == -2) begin
                rstn = wave_rstn;
                i_count = count;
                i_init_trace = init_trace;
                i_trace_en = trace_en;
                i_rd_data = rd_data;
            end

            // Đầu vào ở dòng T được chốt tại cạnh lên kế tiếp.
            @(posedge clk);
            #0.1;
            wave_t = cycle;
            rstn = wave_rstn;
            i_count = count;
            i_init_trace = init_trace;
            i_trace_en = trace_en;
            i_rd_data = rd_data;

            #0.1;

            check_wave("o_data_out", o_data_out, golden_data);
            check_wave("cur", dut.cur, golden_cur);
            check_wave("sh", dut.sh, golden_sh);
            check_wave("d", dut.d, golden_d);
            check_wave("bit_in", dut.bit_in, golden_bit_in);
            check_wave("next_node", dut.next_node, golden_next_node);

            $display("[T%0d] o_data_out=%b cur=%b sh=%b d=%b bit_in=%b next_node=%b",
                     wave_t, o_data_out, dut.cur, dut.sh, dut.d, dut.bit_in, dut.next_node);
        end

        close_wave(fd);
    endtask

    // Mỗi lần gọi thực hiện một bước truy vết.
    task automatic trace_step(
        input logic [2:0] count,
        input logic [3:0] rd_data,
        input logic [1:0] golden_cur
    );
        @(negedge clk);
        i_init_trace = 0;
        i_trace_en = 1;
        i_count = count;
        i_rd_data = rd_data;

        @(posedge clk);
        #1;

        // Sau reset, hai bước đuôi chỉ đổi trạng thái. Dữ liệu ra vẫn bằng 0.
        if (count >= 6) begin
            check(dut.cur === golden_cur && o_data_out === 8'h00,
                  $sformatf("count = %0d | Cần cur = %b, dữ liệu ra = 0 | Nhận cur = %b, ra = %h",
                            count, golden_cur, dut.cur, o_data_out));
        end else begin
            check(dut.cur === golden_cur,
                  $sformatf("count = %0d | Cần cur = %b | Nhận cur = %b",
                            count, golden_cur, dut.cur));
        end
    endtask

    // Kiểm tra thứ tự ưu tiên của các tín hiệu điều khiển cur và sh.
    task automatic test_priorities();
        logic [5:0] saved_sh;

        // Reset bất đồng bộ phải xóa sh trước cạnh lên tiếp theo.
        @(negedge clk);
        rstn = 0;
        i_trace_en = 0;
        i_init_trace = 0;

        #1;
        check(o_data_out === 8'h00, "Reset bất đồng bộ chưa xóa thanh ghi dịch");

        // Bắt đầu truy vết từ trạng thái 00.
        @(negedge clk);
        rstn = 1;
        i_init_trace = 1;

        @(posedge clk);
        #1;
        check(dut.cur === 2'b00, "Trạng thái bắt đầu truy vết phải là 00");

        // Mỗi dòng lần lượt là count, bốn bit quyết định và trạng thái sau cạnh lên.
        trace_step(3'd7, 4'b1000, 2'b01);  // 00 sang 01
        trace_step(3'd6, 4'b0000, 2'b10);  // 01 sang 10
        trace_step(3'd5, 4'b0010, 2'b01);  // 10 sang 01
        trace_step(3'd4, 4'b0100, 2'b11);  // 01 sang 11
        trace_step(3'd3, 4'b0001, 2'b11);  // Giữ 11

        // Khi cả hai tín hiệu cùng bật, cur về 00 còn sh vẫn nhận bit cao của cur cũ.
        @(negedge clk);
        i_init_trace = 1;
        i_trace_en = 1;
        i_count = 3'd2;
        saved_sh = dut.sh;

        @(posedge clk);
        #1;

        check(dut.cur === 2'b00 && dut.sh === {1'b1, saved_sh[5:1]},
              "Khi khởi tạo lại cur, sh vẫn phải dịch vào bit 1 của trạng thái 11");

        // Tắt cả hai tín hiệu để kiểm tra khả năng giữ dữ liệu.
        @(negedge clk);
        i_init_trace = 0;
        i_trace_en = 0;
        saved_sh = dut.sh;

        @(posedge clk);
        #1;

        check(dut.cur === 2'b00 && dut.sh === saved_sh,
              "cur hoặc sh thay đổi khi không có yêu cầu cập nhật");

        // Chỉ sh có chân reset. Khi đang reset, cur vẫn có thể chuyển từ 00 sang 01.
        @(negedge clk);
        rstn = 0;
        i_trace_en = 1;
        i_count = 3'd2;
        i_rd_data = 4'b1000;

        #1;
        check(o_data_out === 8'h00, "Reset phải xóa sh trước cạnh lên");

        @(posedge clk);
        #1;

        check(dut.cur === 2'b01 && o_data_out === 8'h00,
              "Trong lúc reset, cur phải chuyển sang 01 và sh phải giữ giá trị 0");
    endtask

    initial begin
        $timeformat(-9, 1, " ns", 0);
        clk = 0;
        rstn = 1;

        test_waveform();
        test_priorities();

        $display("[TC08] Đã kiểm tra bốn trạng thái, khởi tạo truy vết, dịch, giữ dữ liệu và reset.");
        $display("[DUT] TC08 | %0d phép kiểm tra đúng", checks);
        $finish;
    end

    initial begin
        #100_000;
        $fatal(1, "[FAIL] TC08 | Quá thời gian chờ hoàn thành");
    end
endmodule
