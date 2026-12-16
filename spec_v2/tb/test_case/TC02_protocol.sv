// Kiểm tra thời điểm nhận khung và cách DUT xử lý yêu cầu trong lúc bận hoặc reset.
task automatic test_protocol();
    localparam logic [15:0] FRAME_1  = 16'h3117;
    localparam logic [7:0]  GOLDEN_1 = 8'h6C;
    localparam logic [7:0]  GOLDEN_2 = 8'hA4;

    logic [15:0] frame_2;
    int frames_before_reset;

    // Đảo bit thấp nhất của từ mã để tạo khung thứ hai.
    frame_2 = encode(GOLDEN_2) ^ 16'h0001;

    // Mỗi lần gọi tick tương ứng một chu kỳ. Hai tham số đầu là enable và dữ liệu vào.
    repeat (3) tick(0, 16'hFFFF);
    reset_top(1);
    repeat (2) tick(0, 16'h0000);

    $display("[TC02] DUT ở trạng thái rỗi và bỏ qua yêu cầu trong lúc reset.");

    // Nhận khung 1 tại T0. Giữ enable và đổi đầu vào khi DUT đang bận.
    tick(1, FRAME_1, GOLDEN_1);

    for (int cycle = 1; cycle <= 37; cycle++) begin
        tick(1, frame_2, GOLDEN_2);
    end

    // T38 là cạnh đầu tiên DUT có thể nhận khung 2.
    tick(1, frame_2, GOLDEN_2);

    for (int cycle = 1; cycle <= 37; cycle++) begin
        tick(0, ~frame_2);
    end

    repeat (3) tick(0, 16'h0000);

    check(frames == 2, "Giữ enable qua T38 phải hoàn thành đúng hai khung");
    $display("[TC02] DUT nhận khung 1 tại T0 và khung 2 tại T38.");

    // Chỉ bật enable tại T37 rồi hạ xuống trước T38.
    tick(1, FRAME_1, GOLDEN_1);

    for (int cycle = 1; cycle < 37; cycle++) begin
        tick(0, frame_2);
    end

    tick(1, frame_2, GOLDEN_2);
    repeat (3) tick(0, 16'h0000);

    check(frames == 3, "DUT nhận thêm khung từ xung enable tại T37");
    $display("[TC02] DUT bỏ qua xung enable chỉ xuất hiện tại T37.");

    // Mỗi lần thử, hủy khung 1 tại một mốc khác nhau rồi gửi lại khung 2.
    for (int reset_cycle = 0; reset_cycle <= 36; reset_cycle++) begin
        frames_before_reset = frames;

        tick(1, FRAME_1, GOLDEN_1);
        repeat (reset_cycle) tick(0, frame_2);

        reset_top(1);
        repeat (2) tick(0, 16'h0000);

        check(frames == frames_before_reset,
              $sformatf("Khung bị hủy sau T%0d vẫn có kết quả", reset_cycle));

        send_frame(frame_2, GOLDEN_2);
        tick(0, 16'h0000);

        check(frames == frames_before_reset + 1,
              $sformatf("Sau reset tại T%0d, khung 2 phải hoàn thành đúng một lần", reset_cycle));

        if ($test$plusargs("CHI_TIET"))
            $display("[TC02] Reset sau T%0d | Đã hủy khung 1 và giải mã đúng khung 2.", reset_cycle);
    end

    // Kéo rstn xuống khi output_done đang ở mức 1.
    send_frame(FRAME_1, GOLDEN_1);
    reset_top(0);
    tick(0, 16'h0000);

    // 2 khung liên tiếp, 1 khung có yêu cầu tại T37, 37 khung sau reset và 1 khung cuối.
    check(frames == 41, $sformatf("Cần hoàn thành 41 khung, nhận được %0d", frames));
    $display("[TC02] Đã thử reset sau T0 đến T36 và trong xung output_done.");
endtask
