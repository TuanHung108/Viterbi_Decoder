`timescale 1ns/1ps

module tb_controller;
    int checks = 0;

    logic        clk;
    logic        rstn;
    logic        i_start_enable;
    wire  [2:0]  o_count;
    wire  [1:0]  o_phase;
    wire         o_accept;
    wire         o_load_pair;
    wire         o_update_pm;
    wire         o_wr_enable;
    wire         o_init_trace;
    wire         o_trace_en;
    wire         o_output_done;

    viterbi_controller dut (
        .clk            (clk),
        .rstn           (rstn),
        .i_start_enable (i_start_enable),
        .o_count        (o_count),
        .o_phase        (o_phase),
        .o_accept       (o_accept),
        .o_load_pair    (o_load_pair),
        .o_update_pm    (o_update_pm),
        .o_wr_enable    (o_wr_enable),
        .o_init_trace   (o_init_trace),
        .o_trace_en     (o_trace_en),
        .o_output_done  (o_output_done)
    );

    always #2.5 clk = ~clk;

    task automatic check(input bit ok, input string message);
        checks++;

        if (!ok)
            $fatal(1, "[FAIL] TC04 | %0t | %s", $time, message);
    endtask

    `include "waveform_io.sv"

    // Kiểm tra FSM và các tín hiệu điều khiển từ lúc reset đến khi kết thúc khung.
    task automatic test_waveform();
        int fd, cycle, fields;
        reg [8*128-1:0] line;
        string extra;

        logic        wave_rstn;
        logic        start_enable;

        logic [2:0]  golden_count;
        logic [1:0]  golden_phase;
        logic        golden_accept;
        logic        golden_load_pair;
        logic        golden_update_pm;
        logic        golden_wr_enable;
        logic        golden_init_trace;
        logic        golden_trace_en;
        logic        golden_output_done;
        logic [1:0]  golden_state;
        logic        golden_last_pm;

        open_wave("viterbi_controller", fd);

        for (int step = -2; step <= 38; step++) begin
            // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
            if ($fgets(line, fd) == 0)
                $fatal(1, "[FAIL] TC04 | Thiếu dữ liệu tại T%0d", step);

            fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %b %b %b %b %b %s",
                             cycle, wave_rstn, start_enable, golden_count, golden_phase,
                             golden_accept, golden_load_pair, golden_update_pm, golden_wr_enable,
                             golden_init_trace, golden_trace_en, golden_output_done,
                             golden_state, golden_last_pm, extra);

            check(fields == 14 && cycle == step,
                  $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

            // Đặt giá trị ban đầu trước cạnh lên đầu tiên.
            if (step == -2) begin
                rstn = wave_rstn;
                i_start_enable = start_enable;
            end

            // Đầu vào ở dòng T được chốt tại cạnh lên kế tiếp.
            @(posedge clk);
            #0.1;
            wave_t = cycle;
            rstn = wave_rstn;
            i_start_enable = start_enable;

            #0.1;

            check_wave("o_count", o_count, golden_count);
            check_wave("o_phase", o_phase, golden_phase);
            check_wave("o_accept", o_accept, golden_accept);
            check_wave("o_load_pair", o_load_pair, golden_load_pair);
            check_wave("o_update_pm", o_update_pm, golden_update_pm);
            check_wave("o_wr_enable", o_wr_enable, golden_wr_enable);
            check_wave("o_init_trace", o_init_trace, golden_init_trace);
            check_wave("o_trace_en", o_trace_en, golden_trace_en);
            check_wave("o_output_done", o_output_done, golden_output_done);

            // Kiểm tra cả trạng thái hiện tại và điều kiện kết thúc tính PM.
            check_wave("state", dut.state, golden_state);
            check_wave("last_pm", dut.last_pm, golden_last_pm);

            $display({"[T%0d] o_count=%b o_phase=%b o_accept=%b o_load_pair=%b",
                      " o_update_pm=%b o_wr_enable=%b o_init_trace=%b o_trace_en=%b",
                      " o_output_done=%b state=%b last_pm=%b"},
                     wave_t, o_count, o_phase, o_accept, o_load_pair, o_update_pm, o_wr_enable,
                     o_init_trace, o_trace_en, o_output_done, dut.state, dut.last_pm);
        end

        close_wave(fd);
    endtask

    initial begin
        $timeformat(-9, 1, " ns", 0);
        clk = 0;
        rstn = 1;

        test_waveform();

        $display("[TC04] FSM, bộ đếm, pha và các tín hiệu điều khiển đều khớp với waveform.");
        $display("[DUT] TC04 | %0d phép kiểm tra đúng", checks);
        $finish;
    end

    initial begin
        #100_000;
        $fatal(1, "[FAIL] TC04 | Quá thời gian chờ hoàn thành");
    end
endmodule
