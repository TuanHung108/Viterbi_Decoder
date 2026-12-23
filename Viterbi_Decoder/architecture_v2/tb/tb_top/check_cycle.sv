// TC02 và TC09 dùng các giá trị dưới đây để kiểm tra DUT ở từng chu kỳ.
localparam logic [1:0] IDLE      = 2'd0;
localparam logic [1:0] CAL_PM    = 2'd1;
localparam logic [1:0] TRACEBACK = 2'd2;

// Kết quả của khung và các thanh ghi truy vết.
logic [7:0] ref_output;
logic [1:0] ref_cur;
logic [5:0] ref_sh;

// Các thanh ghi không có chân reset giữ giá trị X cho đến lần ghi đầu tiên.
logic [5:0] golden_mem_00, golden_mem_01;
logic [3:0] golden_mem_10, golden_mem_11;
logic [1:0] golden_pair;
logic [1:0] golden_pm_a, golden_pm_b;
logic [1:0] golden_pm_c, golden_pm_d, golden_pm_temp;

// Lưu 34 bit để so sánh giá trị trước và trong lúc reset.
function automatic logic [33:0] unreset_regs();
    return {
        dut.u_frame_survivor_bank.mem_00,
        dut.u_frame_survivor_bank.mem_01,
        dut.u_frame_survivor_bank.mem_10,
        dut.u_frame_survivor_bank.mem_11,
        dut.pair,
        dut.pm_a,
        dut.pm_b,
        dut.u_metric_bank.pm_c,
        dut.u_metric_bank.pm_d,
        dut.u_metric_bank.pm_temp,
        dut.u_traceback.cur
    };
endfunction

// Khi rstn = 0, bộ điều khiển phải về IDLE và ngừng xử lý khung.
task automatic check_reset();
    check(dut.u_controller.state === IDLE &&
          dut.count === 3'd0 &&
          dut.phase === 2'd0 &&
          tb.output_done === 1'b0 &&
          tb.output_data === 8'h00,
          "Reset phải đưa FSM về IDLE và xóa count, phase, output_done, output_data");

    check({dut.accept, dut.load_pair, dut.update_pm,
           dut.wr_enable, dut.init_trace, dut.trace_en} === 6'b000000,
          "Các tín hiệu điều khiển phải về 0 trong lúc reset");
endtask

// Cho phép giữ enable ở mức 1 để thử gửi yêu cầu trong lúc reset.
task automatic reset_top(input bit enable_during_reset = 0);
    logic [33:0] saved_regs;

    saved_regs = unreset_regs();
    tb.viterbi_enable = enable_during_reset;

    // Kiểm tra reset bất đồng bộ trước cạnh lên.
    #0.2;
    tb.rstn = 0;
    #0.1;

    check_reset();
    check(unreset_regs() === saved_regs,
          "Thanh ghi không có chân reset đã thay đổi khi rstn xuống 0");

    // Giữ rstn ở mức 0 qua một cạnh lên.
    @(posedge tb.clk);
    #1;

    check_reset();
    check(unreset_regs() === saved_regs,
          "Thanh ghi không có chân reset đã thay đổi tại cạnh lên trong lúc reset");

    age = 0;
    ref_sh = 6'b000000;
    tb.viterbi_enable = 0;

    #0.1;
    tb.rstn = 1;
endtask

// Đối chiếu trạng thái và các tín hiệu điều khiển ngay trước cạnh lên.
task automatic check_control(
    input bit accept_frame,
    input bit calc_pm,
    input bit trace_enable,
    input int step,
    input int phase
);
    logic [1:0] golden_state;
    logic [5:0] golden_control;
    logic [5:0] actual_control;
    bit load_pair;
    bit write_decision;
    bit init_trace;

    if (calc_pm)
        golden_state = CAL_PM;
    else if (trace_enable)
        golden_state = TRACEBACK;
    else
        golden_state = IDLE;

    // Nạp cặp kế tiếp ở cuối pha 3. Bắt đầu lưu quyết định từ bước 3.
    load_pair = calc_pm && (phase == 3) && (step < 7);
    write_decision = calc_pm && (step >= 2);
    init_trace = (age == 29);

    golden_control = {accept_frame, load_pair, calc_pm, write_decision, init_trace, trace_enable};
    actual_control = {dut.accept, dut.load_pair, dut.update_pm,
                      dut.wr_enable, dut.init_trace, dut.trace_en};

    check(dut.u_controller.state === golden_state &&
          dut.count === step[2:0] && dut.phase === phase[1:0],
          $sformatf("Trước T%0d | state/count/phase | Cần %b/%0d/%0d | Nhận %b/%b/%b",
                    age, golden_state, step, phase, dut.u_controller.state, dut.count, dut.phase));

    check(actual_control === golden_control,
          $sformatf("T%0d | accept/load_pair/update_pm/wr_enable/init_trace/trace_en | Cần %b | Nhận %b",
                    age, golden_control, actual_control));
endtask

// Kiểm tra ACS theo cặp mã gốc và PM của hai trạng thái nguồn trên Trellis.
task automatic check_acs(input int step, input int phase);
    logic [1:0] golden_pair_in;
    logic [1:0] golden_min;
    bit golden_dec;

    int dest, source_a, source_b;
    int bm_a, bm_b;
    int pm_a, pm_b;
    int sum_a, sum_b;
    int clipped_a, clipped_b;

    // Bốn pha lần lượt xử lý các trạng thái đích 00, 10, 01 và 11.
    golden_pair_in = ref_frame[15 - 2 * step -: 2];
    dest = {phase[0], phase[1]};
    source_a = {dest[0], 1'b0};
    source_b = {dest[0], 1'b1};

    bm_a = distance2(golden_pair_in, branch_code(source_a, dest[1]));
    bm_b = distance2(golden_pair_in, branch_code(source_b, dest[1]));

    // Bước đầu dùng PM nguồn A bằng 0, kể cả khi thanh ghi PM chưa được ghi.
    if (step == 0)
        pm_a = 0;
    else
        pm_a = old_pm[step][source_a];

    pm_b = old_pm[step][source_b];
    sum_a = pm_a + bm_a;
    sum_b = pm_b + bm_b;
    clipped_a = clip_pm(sum_a);
    clipped_b = clip_pm(sum_b);

    check(dut.pair === golden_pair_in,
          $sformatf("Cặp mã cần %b, nhận %b", golden_pair_in, dut.pair));

    check(dut.u_acs.bm_a === bm_a[1:0] && dut.u_acs.bm_b === bm_b[1:0],
          "Sai khoảng cách Hamming của hai nhánh");

    if (step >= 1)
        check(dut.pm_a === pm_a[1:0], "Sai PM nguồn A");

    check(dut.u_acs.pm_a_init === pm_a[1:0], "Sai PM khởi tạo của nhánh A");

    check(dut.u_acs.sum_a === sum_a[2:0] && dut.u_acs.pm_sum_a === clipped_a[1:0],
          "Sai tổng PM và BM hoặc giới hạn tổng của nhánh A");

    // Từ bước 3, cả hai đường vào trạng thái đích đều hợp lệ.
    if (step >= 2) begin
        check(dut.pm_b === pm_b[1:0], "Sai PM nguồn B");

        check(dut.u_acs.sum_b === sum_b[2:0] && dut.u_acs.pm_sum_b === clipped_b[1:0],
              "Sai tổng PM và BM hoặc giới hạn tổng của nhánh B");

        check(dut.u_acs.cmp_pm === (clipped_b < clipped_a),
              "Sai kết quả so sánh PM sau khi giới hạn tổng");
    end

    golden_dec = ref_dec[step][dest];
    golden_min = new_pm[step][dest];

    check(dut.dec === golden_dec && dut.pm_min === golden_min,
          $sformatf("Bước %0d, pha %0d | dec/PM | Cần %b/%b | Nhận %b/%b",
                    step + 1, phase, golden_dec, golden_min, dut.dec, dut.pm_min));
endtask

// Tính nội dung bộ nhớ và các thanh ghi PM sau cạnh lên sắp tới.
task automatic predict_registers(
    input bit accept_frame,
    input bit calc_pm,
    input int step,
    input int phase
);
    int dest;
    bit decision;
    logic [1:0] pm_min;

    if (accept_frame) begin
        // Cặp đầu đi thẳng vào ACS. Cặp thứ hai nằm ở hai bit cao của mem_11.
        golden_pair = ref_frame[15:14];
        golden_mem_11[3:2] = ref_frame[13:12];

        for (int index = 0; index < 6; index++) begin
            golden_mem_00[index] = ref_frame[2 * index + 1];
            golden_mem_01[index] = ref_frame[2 * index];
        end
    end else if (calc_pm) begin
        dest = {phase[0], phase[1]};
        decision = ref_dec[step][dest];
        pm_min = new_pm[step][dest];

        // Lấy cặp tiếp theo từ khung gốc để phát hiện lỗi ghi đè trong bộ nhớ.
        if (phase == 3 && step < 7)
            golden_pair = ref_frame[13 - 2 * step -: 2];

        // Hai bước cuối không lưu quyết định của trạng thái 10 và 11.
        if (step >= 2) begin
            case (phase)
                0: golden_mem_00 = {golden_mem_00[4:0], decision};

                1: begin
                    if (step < 6)
                        golden_mem_10 = {golden_mem_10[2:0], decision};
                end

                2: golden_mem_01 = {golden_mem_01[4:0], decision};

                3: begin
                    if (step < 6)
                        golden_mem_11 = {golden_mem_11[2:0], decision};
                end
            endcase
        end

        // Gán đồng thời để các giá trị bên phải đều là PM trước cạnh lên.
        case (phase)
            0, 2: golden_pm_temp = pm_min;

            1: {golden_pm_a, golden_pm_b, golden_pm_c, golden_pm_d} =
               {golden_pm_c, golden_pm_d, golden_pm_temp, pm_min};

            3: {golden_pm_a, golden_pm_b, golden_pm_c, golden_pm_d} =
               {golden_pm_c, golden_pm_temp, golden_pm_d, pm_min};
        endcase
    end
endtask

// mem_00 dịch 6 lần, mem_01 dịch 5 lần, mem_10 và mem_11 dịch 4 lần.
// Vì vậy, các quyết định của cùng một bước nằm ở các vị trí khác nhau.
function automatic logic [3:0] stored_bits(input int step);
    logic [3:0] rd_data;

    rd_data = 4'b0000;

    if (step >= 2) begin
        rd_data[3] = golden_mem_00[7 - step];

        if (step <= 6)
            rd_data[2] = golden_mem_01[6 - step];

        if (step <= 5) begin
            rd_data[1] = golden_mem_10[5 - step];
            rd_data[0] = golden_mem_11[5 - step];
        end
    end

    return rd_data;
endfunction

// Kiểm tra một bước truy vết trước khi chuyển sang trạng thái nguồn.
task automatic check_trace(input int step);
    logic decision;
    logic [1:0] next_node;

    decision = ref_dec[step][ref_cur];
    next_node = {ref_cur[0], decision};

    check(dut.u_traceback.cur === ref_cur, "Sai trạng thái truy vết hiện tại");
    check(dut.rd_data === decision_bus(step), "Các quyết định đọc ra không khớp với Trellis");
    check(dut.u_traceback.d === decision, "Chọn sai bit quyết định");
    check(dut.u_traceback.bit_in === ref_cur[1], "Sai bit dữ liệu khôi phục");

    // Hai bước đuôi chỉ cập nhật trạng thái. Sáu bước còn lại mới dịch dữ liệu.
    if (step < 6)
        ref_sh = {ref_cur[1], ref_sh[5:1]};

    ref_cur = next_node;
    check(dut.u_traceback.next_node === ref_cur, "Sai trạng thái nguồn khi truy vết");
endtask

// Sau cạnh lên, kiểm tra FSM, bộ nhớ, các thanh ghi PM và kết quả truy vết.
task automatic check_after_edge(input bit accept_frame, input bit calc_pm, input bit done);
    logic [1:0] next_state;
    logic [2:0] next_count;
    logic [1:0] next_phase;
    logic [7:0] golden_data;

    next_state = IDLE;
    next_count = 3'd0;
    next_phase = 2'd0;

    // Sau T0, DUT bắt đầu tính PM ở bước 1, pha 0.
    if (accept_frame || (calc_pm && age < 29)) begin
        next_state = CAL_PM;
        next_count = age / 4;
        next_phase = age % 4;
    end else if (age >= 29 && age < 37) begin
        // Sau T29, count bắt đầu từ 7 và giảm dần về 0.
        next_state = TRACEBACK;
        next_count = 36 - age;
    end

    check(dut.u_controller.state === next_state &&
          dut.count === next_count && dut.phase === next_phase,
          $sformatf("Sau T%0d | state/count/phase | Cần %b/%b/%b | Nhận %b/%b/%b",
                    age, next_state, next_count, next_phase, dut.u_controller.state,
                    dut.count, dut.phase));

    check(tb.output_done === done,
          $sformatf("Cần output_done = %b, nhận %b", done, tb.output_done));

    check(dut.u_frame_survivor_bank.mem_00 === golden_mem_00 &&
          dut.u_frame_survivor_bank.mem_01 === golden_mem_01 &&
          dut.u_frame_survivor_bank.mem_10 === golden_mem_10 &&
          dut.u_frame_survivor_bank.mem_11 === golden_mem_11 &&
          dut.pair === golden_pair,
          "Sai nội dung bộ nhớ hoặc cặp mã sau cạnh lên");

    check(dut.pm_a === golden_pm_a && dut.pm_b === golden_pm_b &&
          dut.u_metric_bank.pm_c === golden_pm_c &&
          dut.u_metric_bank.pm_d === golden_pm_d &&
          dut.u_metric_bank.pm_temp === golden_pm_temp,
          "Sai thứ tự hoặc giá trị các thanh ghi PM");

    check(dut.u_traceback.cur === ref_cur && dut.u_traceback.sh === ref_sh,
          "Sai trạng thái hoặc thanh ghi dịch khi truy vết");

    golden_data = {ref_sh, 2'b00};
    check(tb.output_data === golden_data,
          $sformatf("Cần output_data = %h, nhận %h", golden_data, tb.output_data));
endtask

// Mỗi lần gọi tick kiểm tra một chu kỳ. Chỉ lưu expected khi DUT nhận khung.
task automatic tick(
    input bit          en,
    input logic [15:0] rx,
    input logic [7:0]  expected = 0
);
    int step, phase;
    bit accept_frame, calc_pm, trace_enable, done;

    // Đổi đầu vào ở cạnh xuống để dữ liệu ổn định trước cạnh lên.
    @(negedge tb.clk);
    tb.viterbi_enable = en;
    tb.input_data = rx;
    #1;

    accept_frame = (age == 0) && en;
    calc_pm = (age >= 1) && (age <= 29);
    trace_enable = (age >= 30) && (age <= 37);
    done = (age == 37);

    // T1 đến T29 tính PM. T30 đến T37 truy vết từ step = 7 về step = 0.
    step = 0;
    phase = 0;

    if (calc_pm) begin
        step = (age - 1) / 4;
        phase = (age - 1) % 4;
    end else if (trace_enable) begin
        step = 37 - age;
    end

    if (accept_frame) begin
        ref_frame = rx;
        ref_output = expected;
        build_trellis(rx);
    end

    // Kiểm tra các tín hiệu tổ hợp trước khi DUT chốt dữ liệu.
    check_control(accept_frame, calc_pm, trace_enable, step, phase);
    check(dut.rd_data === stored_bits(step), "Sai dữ liệu đọc từ bộ nhớ trước cạnh lên");

    if (calc_pm)
        check_acs(step, phase);

    // Tính trước các giá trị mà DUT phải lưu ở cạnh lên sắp tới.
    predict_registers(accept_frame, calc_pm, step, phase);

    if (age == 29)
        ref_cur = 2'b00;

    if (trace_enable)
        check_trace(step);

    @(posedge tb.clk);
    #1;
    check_after_edge(accept_frame, calc_pm, done);

    // T37 kết thúc khung. Tại cạnh tiếp theo, DUT có thể nhận khung mới.
    if (done) begin
        check(tb.output_data === ref_output,
              $sformatf("Cần kết quả 0x%02h, nhận 0x%02h", ref_output, tb.output_data));
        check(ref_cur === 2'b00, "Truy vết không về trạng thái 00");

        frames++;
        age = 0;
    end else if (accept_frame || age != 0) begin
        age++;
    end
endtask

// Bật enable tại T0 rồi giữ ở mức 0 từ T1 đến T37.
task automatic send_frame(input logic [15:0] rx, input logic [7:0] expected);
    tick(1, rx, expected);
    repeat (37) tick(0, rx);
endtask
