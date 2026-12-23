`timescale 1ns/1ps

module tb_metric_bank;
    int checks = 0;

    logic        clk;
    logic        i_update_pm;
    logic [1:0]  i_phase;
    logic [1:0]  i_pm_min;
    wire  [1:0]  o_pm_a;
    wire  [1:0]  o_pm_b;

    path_metric_bank dut (
        .clk         (clk),
        .i_update_pm (i_update_pm),
        .i_phase     (i_phase),
        .i_pm_min    (i_pm_min),
        .o_pm_a      (o_pm_a),
        .o_pm_b      (o_pm_b)
    );

    always #2.5 clk = ~clk;

    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok)
            $fatal(1, "[FAIL] TC06 | %0t | %s", $time, message);
    endtask

    `include "waveform_io.sv"

    // Đối chiếu năm thanh ghi PM với ví dụ trong đặc tả.
    task automatic test_waveform();
        int fd, cycle, fields;
        reg [8*128-1:0] line;
        string extra;

        logic        update_pm;
        logic [1:0]  phase;
        logic [1:0]  pm_min;

        logic [1:0]  golden_pm_a;
        logic [1:0]  golden_pm_b;
        logic [1:0]  golden_pm_c;
        logic [1:0]  golden_pm_d;
        logic [1:0]  golden_pm_temp;

        open_wave("path_metric_bank", fd);

        for (int step = -2; step <= 38; step++) begin
            // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
            if ($fgets(line, fd) == 0)
                $fatal(1, "[FAIL] TC06 | Thiếu dữ liệu tại T%0d", step);

            fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %s",
                             cycle, update_pm, phase, pm_min, golden_pm_a, golden_pm_b,
                             golden_pm_c, golden_pm_d, golden_pm_temp, extra);

            check(fields == 9 && cycle == step,
                  $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

            // Đặt giá trị ban đầu trước cạnh lên đầu tiên.
            if (step == -2) begin
                i_update_pm = update_pm;
                i_phase = phase;
                i_pm_min = pm_min;
            end

            // Đầu vào ở dòng T được chốt tại cạnh lên kế tiếp.
            @(posedge clk);
            #0.1;
            wave_t = cycle;
            i_update_pm = update_pm;
            i_phase = phase;
            i_pm_min = pm_min;

            #0.1;

            check_wave("o_pm_a", o_pm_a, golden_pm_a);
            check_wave("o_pm_b", o_pm_b, golden_pm_b);
            check_wave("pm_c", dut.pm_c, golden_pm_c);
            check_wave("pm_d", dut.pm_d, golden_pm_d);
            check_wave("pm_temp", dut.pm_temp, golden_pm_temp);

            $display("[T%0d] o_pm_a=%b o_pm_b=%b pm_c=%b pm_d=%b pm_temp=%b",
                     wave_t, o_pm_a, o_pm_b, dut.pm_c, dut.pm_d, dut.pm_temp);
        end

        close_wave(fd);
    endtask

    // Kiểm tra thứ tự luân chuyển PM ở từng pha.
    task automatic test_rotation();
        logic [1:0] golden_a, golden_b, golden_c, golden_d, golden_temp;

        for (int enable = 0; enable <= 1; enable++) begin
            for (int phase = 0; phase < 4; phase++) begin
                @(negedge clk);
                i_update_pm = enable[0];
                i_phase = phase[1:0];
                i_pm_min = i_phase + 2'd1;

                // Nếu không cập nhật, cả năm thanh ghi phải giữ giá trị trước cạnh lên.
                golden_a = o_pm_a;
                golden_b = o_pm_b;
                golden_c = dut.pm_c;
                golden_d = dut.pm_d;
                golden_temp = dut.pm_temp;

                // Mọi giá trị bên phải đều được lấy trước khi DUT cập nhật PM.
                if (i_update_pm) begin
                    case (i_phase)
                        2'd0, 2'd2: begin
                            golden_temp = i_pm_min;
                        end

                        2'd1: begin
                            golden_a = dut.pm_c;
                            golden_b = dut.pm_d;
                            golden_c = dut.pm_temp;
                            golden_d = i_pm_min;
                        end

                        2'd3: begin
                            golden_a = dut.pm_c;
                            golden_b = dut.pm_temp;
                            golden_c = dut.pm_d;
                            golden_d = i_pm_min;
                        end
                    endcase
                end

                @(posedge clk);
                #1;

                check(o_pm_a === golden_a && o_pm_b === golden_b &&
                      dut.pm_c === golden_c && dut.pm_d === golden_d &&
                      dut.pm_temp === golden_temp,
                      $sformatf("Sai thứ tự PM khi i_update_pm = %b, i_phase = %0d",
                                i_update_pm, i_phase));
            end
        end
    endtask

    initial begin
        $timeformat(-9, 1, " ns", 0);
        clk = 0;

        test_waveform();
        test_rotation();

        $display("[TC06] Đã kiểm tra cả bốn pha khi giữ và khi cập nhật PM.");
        $display("[DUT] TC06 | %0d phép kiểm tra đúng", checks);
        $finish;
    end

    initial begin
        #100_000;
        $fatal(1, "[FAIL] TC06 | Quá thời gian chờ hoàn thành");
    end
endmodule
