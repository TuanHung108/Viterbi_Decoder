// Dùng force và release để kiểm tra hai nhánh default trong RTL.
task automatic test_default_paths();
    localparam logic [15:0] FRAME  = 16'h3117;
    localparam logic [7:0]  GOLDEN = 8'h6C;

    logic [2:0] saved_count;
    logic [1:0] saved_phase;

    // Đưa bộ điều khiển vào trạng thái tính PM.
    tick(1, FRAME, GOLDEN);
    repeat (6) tick(0, 16'h0000);

    @(negedge tb.clk);
    tb.viterbi_enable = 0;
    saved_count = dut.count;
    saved_phase = dut.phase;

    // Mã trạng thái 11 không thuộc ba trạng thái hoạt động của FSM.
    force dut.u_controller.state = 2'b11;
    #1;

    check({dut.accept, dut.load_pair, dut.update_pm, dut.wr_enable,
           dut.init_trace, dut.trace_en} === 6'b000000,
          "Khi state = 11, các tín hiệu điều khiển phải về 0");

    release dut.u_controller.state;

    // Sau khi nhả force, FSM cập nhật trạng thái tại cạnh lên kế tiếp.
    @(posedge tb.clk);
    #1;

    check(dut.u_controller.state === 2'b00 &&
          dut.count === saved_count &&
          dut.phase === saved_phase &&
          tb.output_done === 1'b0,
          "FSM phải về IDLE, giữ count và phase, đồng thời hạ output_done");

    $display("[TC09] FSM đã về IDLE sau khi ép state = 11.");

    // Khung đang xử lý đã bị ngắt. Đưa bộ đếm chu kỳ của testbench về 0.
    age = 0;

    // Khi cur chưa xác định, khối truy vết phải chọn d = 0.
    force dut.u_traceback.cur = 2'bxx;
    #0.2;

    check(dut.u_traceback.d === 1'b0, "Khi cur = xx, d phải bằng 0");
    release dut.u_traceback.cur;

    $display("[TC09] Khối truy vết trả về d = 0 khi cur = xx.");

    // Gửi lại khung sau khi bỏ force và reset DUT.
    reset_top();
    send_frame(FRAME, GOLDEN);
    tick(0, 16'h0000);

    $display("[TC09] Sau reset, khung 0x%04h cho kết quả 0x%02h.", FRAME, GOLDEN);
endtask
