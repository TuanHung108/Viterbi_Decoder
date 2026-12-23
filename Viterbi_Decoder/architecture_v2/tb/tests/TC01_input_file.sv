// Kiểm tra chức năng giải mã với bộ dữ liệu được cung cấp.
task test_input_file();
    int fi, fo, row;
    reg [8*64-1:0] line_in, line_out;
    logic [15:0] rx;
    logic [7:0] golden;

    // Mở file dữ liệu đầu vào và kết quả mong đợi.
    fi = $fopen({data_dir, "/input.txt"}, "r");
    fo = $fopen({data_dir, "/output.txt"}, "r");

    if (fi == 0 || fo == 0)
        $fatal(1, "[FAIL] TC01 | Không mở được hai file trong %s", data_dir);

    // Reset một lần trước khi gửi khung đầu tiên.
    tb.rstn = 0;
    repeat (2) @(negedge tb.clk);
    tb.rstn = 1;

    row = 0;

    // Đọc lần lượt từng dòng trong hai file.
    while ($fgets(line_in, fi) != 0) begin
        row++;

        if ($fgets(line_out, fo) == 0)
            $fatal(1, "[FAIL] TC01 | Thiếu dòng %0d trong output.txt", row);

        if ($sscanf(line_in, "%b", rx) != 1 ||
            $sscanf(line_out, "%b", golden) != 1)
            $fatal(1, "[FAIL] TC01 | Không đọc được dữ liệu dòng %0d", row);

        // Đặt dữ liệu ở cạnh xuống, giữ enable trong một chu kỳ.
        tb.input_data = rx;
        tb.viterbi_enable = 1;
        @(negedge tb.clk);
        tb.viterbi_enable = 0;

        // Chờ DUT hoàn thành giải mã.
        while (tb.output_done !== 1'b1)
            @(negedge tb.clk);

        // So sánh kết quả giải mã với golden.
        if (tb.output_data !== golden)
            $fatal(1, "[FAIL] TC01 | Dòng %0d | vào=%b | golden=%b | DUT=%b",
                   row, rx, golden, tb.output_data);

        checks++;
        frames++;

        if ($test$plusargs("CHI_TIET"))
            $display("[TC01] Dòng %0d | vào=%b | golden=%b | DUT=%b | Đúng",
                     row, rx, golden, tb.output_data);
    end

    // Kiểm tra hai file có cùng số dòng dữ liệu.
    if (row == 0)
        $fatal(1, "[FAIL] TC01 | input.txt rỗng");

    if ($fgets(line_out, fo) != 0)
        $fatal(1, "[FAIL] TC01 | output.txt có nhiều dòng hơn input.txt");

    $fclose(fi);
    $fclose(fo);

    $display("[TC01] Đúng %0d/%0d khung.", frames, row);

endtask