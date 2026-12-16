// Kiểm tra các tín hiệu của Top khi giải mã khung 0x3117.
task automatic test_waveform();
    int fd, cycle, fields;
    reg [8*128-1:0] line;
    string extra;

    logic        rstn;
    logic        enable_in;
    logic [15:0] frame_data;

    logic [7:0]  golden_data;
    logic        golden_done;
    logic        golden_accept;
    logic        golden_load_pair;
    logic        golden_update_pm;
    logic        golden_wr_enable;
    logic        golden_init_trace;
    logic        golden_trace_en;
    logic [2:0]  golden_count;
    logic [1:0]  golden_phase;
    logic [1:0]  golden_pair;
    logic [1:0]  golden_pm_a;
    logic [1:0]  golden_pm_b;
    logic [1:0]  golden_pm_min;
    logic        golden_dec;
    logic [3:0]  golden_rd_data;

    open_wave("viterbi_top", fd);

    for (int step = -2; step <= 38; step++) begin
        // Đọc đúng một mốc. Cột extra chỉ nhận dữ liệu nếu dòng bị thừa cột.
        if ($fgets(line, fd) == 0)
            $fatal(1, "[FAIL] TC03 | Thiếu dữ liệu tại T%0d", step);

        fields = $sscanf(line, "%d %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %b %s",
                         cycle, rstn, enable_in, frame_data, golden_data, golden_done,
                         golden_accept, golden_load_pair, golden_update_pm, golden_wr_enable,
                         golden_init_trace, golden_trace_en, golden_count, golden_phase,
                         golden_pair, golden_pm_a, golden_pm_b, golden_pm_min, golden_dec,
                         golden_rd_data, extra);

        check(fields == 20 && cycle == step,
              $sformatf("Sai số cột hoặc thứ tự dòng tại T%0d", step));

        // Đặt giá trị ban đầu trước cạnh lên đầu tiên.
        if (step == -2) begin
            tb.rstn = rstn;
            tb.viterbi_enable = enable_in;
            tb.input_data = frame_data;
        end

        // Đầu vào ở dòng T được chốt tại cạnh lên kế tiếp.
        @(posedge tb.clk);
        #0.1;
        wave_t = cycle;
        tb.rstn = rstn;
        tb.viterbi_enable = enable_in;
        tb.input_data = frame_data;

        #0.1;

        // Khung 0x3117 phải cho kết quả 0x6C, với một xung done tại T37.
        if (cycle == 37) begin
            check(tb.output_done === 1'b1 && tb.output_data === 8'h6C,
                  "T37 phải có output_done = 1 và output_data = 0x6C");
        end else begin
            check(tb.output_done === 1'b0,
                  $sformatf("T%0d phải có output_done = 0", cycle));
        end

        check_wave("output_data", tb.output_data, golden_data);
        check_wave("output_done", tb.output_done, golden_done);

        // Tín hiệu điều khiển, bộ đếm bước và pha tính PM.
        check_wave("accept", dut.accept, golden_accept);
        check_wave("load_pair", dut.load_pair, golden_load_pair);
        check_wave("update_pm", dut.update_pm, golden_update_pm);
        check_wave("wr_enable", dut.wr_enable, golden_wr_enable);
        check_wave("init_trace", dut.init_trace, golden_init_trace);
        check_wave("trace_en", dut.trace_en, golden_trace_en);
        check_wave("count", dut.count, golden_count);
        check_wave("phase", dut.phase, golden_phase);

        // Cặp mã, PM và các bit quyết định.
        check_wave("pair", dut.pair, golden_pair);
        check_wave("pm_a", dut.pm_a, golden_pm_a);
        check_wave("pm_b", dut.pm_b, golden_pm_b);
        check_wave("pm_min", dut.pm_min, golden_pm_min);
        check_wave("dec", dut.dec, golden_dec);
        check_wave("rd_data", dut.rd_data, golden_rd_data);

        $display({"[T%0d] output_data=%b output_done=%b accept=%b load_pair=%b",
                  " update_pm=%b wr_enable=%b init_trace=%b trace_en=%b count=%b",
                  " phase=%b pair=%b pm_a=%b pm_b=%b pm_min=%b dec=%b rd_data=%b"},
                 wave_t, tb.output_data, tb.output_done, dut.accept, dut.load_pair,
                 dut.update_pm, dut.wr_enable, dut.init_trace, dut.trace_en, dut.count,
                 dut.phase, dut.pair, dut.pm_a, dut.pm_b, dut.pm_min, dut.dec, dut.rd_data);
    end

    close_wave(fd);
    frames++;

    $display("[TC03] Khung 0x3117 cho kết quả 0x6C tại T37. T38, output_done về 0.");
endtask
