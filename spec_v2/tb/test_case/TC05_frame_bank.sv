`timescale 1ns/1ps

module tb_frame_bank;
    int checks = 0;

    logic        clk;
    logic        i_accept;
    logic [15:0] i_frame_data;
    logic [2:0]  i_count;
    logic        i_load_pair;
    logic        i_wr_enable;
    logic [1:0]  i_phase;
    logic        i_dec;
    wire  [1:0]  o_pair;
    wire  [3:0]  o_rd_data;

    frame_survivor_bank dut (
        .clk          (clk),
        .i_accept     (i_accept),
        .i_frame_data (i_frame_data),
        .i_count      (i_count),
        .i_load_pair  (i_load_pair),
        .i_wr_enable  (i_wr_enable),
        .i_phase      (i_phase),
        .i_dec        (i_dec),
        .o_pair       (o_pair),
        .o_rd_data    (o_rd_data)
    );

    always #2.5 clk = ~clk;

    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok)
            $fatal(1, "[FAIL] TC05 | %0t | %s", $time, message);
    endtask

    `include "waveform_io.sv"

    // Kiểm tra cặp mã đọc ra và các bit quyết định lưu trong bộ nhớ.
    task automatic test_waveform();
        int fd, cycle, fields;
        reg [8*128-1:0] line;
        string extra;

        logic        accept;
        logic [15:0] frame_data;
        logic [2:0]  count;
        logic        load_pair;
        logic        wr_enable;
        logic [1:0]  phase;
        logic        dec;

        logic [1:0]  golden_pair;
        logic [3:0]  golden_rd_data;
        logic [5:0]  golden_mem_00;
        logic [5:0]  golden_mem_01;
        logic [3:0]  golden_mem_10;
        logic [3:0]  golden_mem_11;

        open_wave("frame_survivor_bank", fd);

        for (int step = -2; step <= 38; step++) begin
            // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
            if ($fgets(line, fd) == 0)
                $fatal(1, "[FAIL] TC05 | Thiếu dữ liệu tại T%0d", step);

            fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %b %b %b %b %b %s",
                             cycle, accept, frame_data, count, load_pair, wr_enable, phase, dec,
                             golden_pair, golden_rd_data, golden_mem_00, golden_mem_01,
                             golden_mem_10, golden_mem_11, extra);

            check(fields == 14 && cycle == step,
                  $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

            // Đặt giá trị ban đầu trước cạnh lên đầu tiên.
            if (step == -2) begin
                i_accept = accept;
                i_frame_data = frame_data;
                i_count = count;
                i_load_pair = load_pair;
                i_wr_enable = wr_enable;
                i_phase = phase;
                i_dec = dec;
            end

            // Đầu vào ở dòng T được chốt tại cạnh lên kế tiếp.
            @(posedge clk);
            #0.1;
            wave_t = cycle;
            i_accept = accept;
            i_frame_data = frame_data;
            i_count = count;
            i_load_pair = load_pair;
            i_wr_enable = wr_enable;
            i_phase = phase;
            i_dec = dec;

            #0.1;

            check_wave("o_pair", o_pair, golden_pair);
            check_wave("o_rd_data", o_rd_data, golden_rd_data);

            // Kiểm tra nội dung bốn thanh ghi sau cạnh lên.
            check_wave("mem_00", dut.mem_00, golden_mem_00);
            check_wave("mem_01", dut.mem_01, golden_mem_01);
            check_wave("mem_10", dut.mem_10, golden_mem_10);
            check_wave("mem_11", dut.mem_11, golden_mem_11);

            $display({"[T%0d] o_pair=%b o_rd_data=%b mem_00=%b mem_01=%b mem_10=%b",
                      " mem_11=%b"},
                     wave_t, o_pair, o_rd_data, dut.mem_00, dut.mem_01, dut.mem_10, dut.mem_11);
        end

        close_wave(fd);
    endtask

    // Kiểm tra các trường hợp có nhiều tín hiệu điều khiển cùng lên 1.
    task automatic test_priorities();
        logic [5:0] golden_mem_00, golden_mem_01;
        logic [3:0] golden_mem_10, golden_mem_11;
        logic [1:0] golden_pair;

        // Nhận khung mới cùng lúc với yêu cầu ghi và nạp cặp mã.
        @(negedge clk);
        i_accept = 1;
        i_wr_enable = 1;
        i_load_pair = 1;
        i_frame_data = 16'h6CA9;
        i_count = 3'd2;
        i_phase = 2'd3;
        i_dec = 0;

        // Hai dãy 00 và 01 lần lượt nhận các bit lẻ và chẵn của 12 bit thấp.
        for (int index = 0; index < 6; index++) begin
            golden_mem_00[index] = i_frame_data[2 * index + 1];
            golden_mem_01[index] = i_frame_data[2 * index];
        end

        // Khi nhận khung, mem_10 và hai bit thấp của mem_11 vẫn giữ giá trị cũ.
        golden_mem_10 = dut.mem_10;
        golden_mem_11 = {i_frame_data[13:12], dut.mem_11[1:0]};
        golden_pair = i_frame_data[15:14];

        @(posedge clk);
        #1;

        check(dut.mem_00 === golden_mem_00 &&
              dut.mem_01 === golden_mem_01 &&
              dut.mem_10 === golden_mem_10 &&
              dut.mem_11 === golden_mem_11 &&
              o_pair === golden_pair,
              "Khi i_accept = 1, nhận khung phải được ưu tiên hơn ghi và nạp cặp mã");

        // Nạp cặp mã từ giá trị trước khi dịch mem_00 tại cùng một cạnh lên.
        @(negedge clk);
        i_accept = 0;
        i_phase = 2'd0;

        golden_pair = {golden_mem_00[5], golden_mem_01[5]};
        golden_mem_00 = {golden_mem_00[4:0], i_dec};

        @(posedge clk);
        #1;

        check(o_pair === golden_pair && dut.mem_00 === golden_mem_00,
              "o_pair phải lấy cặp mã trước khi mem_00 dịch");

        // Ở bước 7, pha 1 và pha 3 không được ghi vào mem_10 và mem_11.
        @(negedge clk);
        i_load_pair = 0;
        i_wr_enable = 1;
        i_count = 3'd6;
        i_phase = 2'd1;

        @(posedge clk);
        #1;

        check(dut.mem_10 === golden_mem_10 && o_pair === golden_pair,
              "Bước 7, pha 1 phải giữ nguyên mem_10 và o_pair");

        @(negedge clk);
        i_phase = 2'd3;

        @(posedge clk);
        #1;

        check(dut.mem_11 === golden_mem_11 && o_pair === golden_pair,
              "Bước 7, pha 3 phải giữ nguyên mem_11 và o_pair");

        // Tắt ghi. Cả bốn thanh ghi và cặp mã đầu ra phải giữ nguyên.
        @(negedge clk);
        i_wr_enable = 0;

        @(posedge clk);
        #1;

        check(dut.mem_00 === golden_mem_00 &&
              dut.mem_01 === golden_mem_01 &&
              dut.mem_10 === golden_mem_10 &&
              dut.mem_11 === golden_mem_11 &&
              o_pair === golden_pair,
              "Bộ nhớ hoặc o_pair thay đổi khi không có yêu cầu cập nhật");
    endtask

    initial begin
        $timeformat(-9, 1, " ns", 0);
        clk = 0;

        test_waveform();
        test_priorities();

        $display("[TC05] Đã kiểm tra ưu tiên nhận khung, nạp cặp mã, chặn ghi và giữ dữ liệu.");
        $display("[DUT] TC05 | %0d phép kiểm tra đúng", checks);
        $finish;
    end

    initial begin
        #100_000;
        $fatal(1, "[FAIL] TC05 | Quá thời gian chờ hoàn thành");
    end
endmodule
