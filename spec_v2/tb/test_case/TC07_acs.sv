`timescale 1ns/1ps

module tb_acs;
    int checks = 0;

    logic [2:0]  i_count;
    logic [1:0]  i_phase;
    logic [1:0]  i_pair;
    logic [1:0]  i_pm_a;
    logic [1:0]  i_pm_b;
    wire  [1:0]  o_pm_min;
    wire         o_dec;

    add_compare_select_unit dut (
        .i_count  (i_count),
        .i_phase  (i_phase),
        .i_pair   (i_pair),
        .i_pm_a   (i_pm_a),
        .i_pm_b   (i_pm_b),
        .o_pm_min (o_pm_min),
        .o_dec    (o_dec)
    );

    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok)
            $fatal(1, "[FAIL] TC07 | %0t | %s", $time, message);
    endtask

    `include "waveform_io.sv"

    // Đối chiếu kết quả chọn nhánh và các giá trị trung gian của ACS.
    task automatic test_waveform();
        int fd, cycle, fields;
        reg [8*128-1:0] line;
        string extra;

        logic [2:0]  count;
        logic [1:0]  phase;
        logic [1:0]  pair;
        logic [1:0]  pm_a;
        logic [1:0]  pm_b;

        logic [1:0]  golden_pm_min;
        logic        golden_dec;
        logic        golden_u;
        logic        golden_p;
        logic        golden_err_g111;
        logic        golden_err_g101;
        logic        golden_bm_one;
        logic [1:0]  golden_bm_a;
        logic [1:0]  golden_bm_b;
        logic        golden_first_pair;
        logic        golden_force_dec0;
        logic [1:0]  golden_pm_a_init;
        logic [2:0]  golden_sum_a;
        logic [2:0]  golden_sum_b;
        logic [1:0]  golden_pm_sum_a;
        logic [1:0]  golden_pm_sum_b;
        logic        golden_cmp_pm;

        open_wave("add_compare_select_unit", fd);

        for (int step = -2; step <= 38; step++) begin
            // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
            if ($fgets(line, fd) == 0)
                $fatal(1, "[FAIL] TC07 | Thiếu dữ liệu tại T%0d", step);

            fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %s",
                             cycle, count, phase, pair, pm_a, pm_b, golden_pm_min, golden_dec,
                             golden_u, golden_p, golden_err_g111, golden_err_g101, golden_bm_one,
                             golden_bm_a, golden_bm_b, golden_first_pair, golden_force_dec0,
                             golden_pm_a_init, golden_sum_a, golden_sum_b, golden_pm_sum_a,
                             golden_pm_sum_b, golden_cmp_pm, extra);

            check(fields == 23 && cycle == step,
                  $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

            // ACS là mạch tổ hợp. Giữ mỗi bộ đầu vào trong 5 ns.
            wave_t = cycle;
            i_count = count;
            i_phase = phase;
            i_pair = pair;
            i_pm_a = pm_a;
            i_pm_b = pm_b;

            #0.2;

            check_wave("o_pm_min", o_pm_min, golden_pm_min);
            check_wave("o_dec", o_dec, golden_dec);

            // Kiểm tra hai nhánh đi vào trạng thái đích và khoảng cách Hamming.
            check_wave("u", dut.u, golden_u);
            check_wave("p", dut.p, golden_p);
            check_wave("err_g111", dut.err_g111, golden_err_g111);
            check_wave("err_g101", dut.err_g101, golden_err_g101);
            check_wave("bm_one", dut.bm_one, golden_bm_one);
            check_wave("bm_a", dut.bm_a, golden_bm_a);
            check_wave("bm_b", dut.bm_b, golden_bm_b);

            // Kiểm tra khởi tạo, cộng PM, giới hạn tổng và so sánh.
            check_wave("first_pair", dut.first_pair, golden_first_pair);
            check_wave("force_dec0", dut.force_dec0, golden_force_dec0);
            check_wave("pm_a_init", dut.pm_a_init, golden_pm_a_init);
            check_wave("sum_a", dut.sum_a, golden_sum_a);
            check_wave("sum_b", dut.sum_b, golden_sum_b);
            check_wave("pm_sum_a", dut.pm_sum_a, golden_pm_sum_a);
            check_wave("pm_sum_b", dut.pm_sum_b, golden_pm_sum_b);
            check_wave("cmp_pm", dut.cmp_pm, golden_cmp_pm);

            $display({"[T%0d] o_pm_min=%b o_dec=%b u=%b p=%b err_g111=%b err_g101=%b",
                      " bm_one=%b bm_a=%b bm_b=%b first_pair=%b force_dec0=%b",
                      " pm_a_init=%b sum_a=%b sum_b=%b pm_sum_a=%b pm_sum_b=%b",
                      " cmp_pm=%b"},
                     wave_t, o_pm_min, o_dec, dut.u, dut.p, dut.err_g111, dut.err_g101,
                     dut.bm_one, dut.bm_a, dut.bm_b, dut.first_pair, dut.force_dec0,
                     dut.pm_a_init, dut.sum_a, dut.sum_b, dut.pm_sum_a, dut.pm_sum_b, dut.cmp_pm);

            #4.8;
        end

        close_wave(fd);
    endtask

    `include "reference.sv"

    // Kiểm tra tất cả tổ hợp đầu vào của riêng khối ACS.
    task automatic test_truth_table();
        int source_a, source_b;
        int bm_a, bm_b;
        int sum_a, sum_b;
        int pm_a, pm_b;

        logic       golden_dec;
        logic [1:0] golden_pm;

        // Năm cổng vào có tổng cộng 11 bit, tương ứng 2.048 tổ hợp.
        for (int vector = 0; vector < 2048; vector++) begin
            i_count = vector[10:8];
            i_phase = vector[7:6];
            i_pair = vector[5:4];
            i_pm_a = vector[3:2];
            i_pm_b = vector[1:0];

            // Hai trạng thái nguồn chỉ khác nhau ở bit thấp nhất.
            // Bit thấp của i_phase là bit dữ liệu dùng để tính cặp mã.
            source_a = {i_phase[1], 1'b0};
            source_b = {i_phase[1], 1'b1};

            bm_a = distance2(i_pair, branch_code(source_a, i_phase[0]));
            bm_b = distance2(i_pair, branch_code(source_b, i_phase[0]));

            // Ở bước đầu, PM nguồn A bằng 0.
            if (i_count == 0)
                sum_a = bm_a;
            else
                sum_a = i_pm_a + bm_a;

            sum_b = i_pm_b + bm_b;

            // Giới hạn từng tổng ở 3 trước khi so sánh.
            pm_a = clip_pm(sum_a);
            pm_b = clip_pm(sum_b);

            // Hai bước đầu chỉ chọn A. Từ bước 3, B phải có PM nhỏ hơn A.
            golden_dec = (i_count >= 2) && (pm_b < pm_a);
            golden_pm = golden_dec ? pm_b[1:0] : pm_a[1:0];

            #1;

            check(dut.bm_a === bm_a[1:0] && dut.bm_b === bm_b[1:0],
                  $sformatf("Sai khoảng cách Hamming ở pha %0d, cặp mã %b", i_phase, i_pair));

            check(dut.sum_a === sum_a[2:0] && dut.sum_b === sum_b[2:0],
                  $sformatf("Sai tổng PM và BM ở tổ hợp %011b", vector[10:0]));

            check(dut.pm_sum_a === pm_a[1:0] && dut.pm_sum_b === pm_b[1:0],
                  $sformatf("Sai PM sau khi giới hạn ở 3, tổng A = %0d, tổng B = %0d",
                            sum_a, sum_b));

            check(dut.cmp_pm === (pm_a > pm_b),
                  $sformatf("So sánh sai khi PM nhánh A = %0d, PM nhánh B = %0d", pm_a, pm_b));

            check(o_pm_min === golden_pm && o_dec === golden_dec,
                  $sformatf("Vào = %011b | Cần PM = %b, dec = %b | DUT trả PM = %b, dec = %b",
                            vector[10:0], golden_pm, golden_dec, o_pm_min, o_dec));
        end

        $display("[TC07] Đúng 2048/2048 tổ hợp đầu vào của ACS.");
    endtask

    initial begin
        $timeformat(-9, 1, " ns", 0);

        test_waveform();
        test_truth_table();

        $display("[DUT] TC07 | %0d phép kiểm tra đúng", checks);
        $finish;
    end

    initial begin
        #100_000;
        $fatal(1, "[FAIL] TC07 | Quá thời gian chờ hoàn thành");
    end
endmodule
