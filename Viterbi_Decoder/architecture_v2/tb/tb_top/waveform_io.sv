// Mốc đang đối chiếu với bảng waveform, từ T-2 đến T38.
integer wave_t;

// Mỗi khối có một file dữ liệu trùng tên module.
task automatic open_wave(input string name, output int fd);
    string wave_dir;
    string file_path;

    if (!$value$plusargs("WAVE_DIR=%s", wave_dir))
        wave_dir = "../data/spec_waveform";

    file_path = {wave_dir, "/", name, ".txt"};
    fd = $fopen(file_path, "r");

    check(fd != 0, {"Không mở được file ", file_path});
    $display("[Định thời] %s, đối chiếu 41 mốc từ T-2 đến T38.", name);
endtask

// Bit X trong bảng phải khớp với bit X của thanh ghi chưa được ghi.
task automatic check_wave(
    input string       name,
    input logic [15:0] actual,
    input logic [15:0] expected
);
    check(actual === expected,
          $sformatf("T%0d | %s | Cần %0b | Nhận %0b", wave_t, name, expected, actual));
endtask

// Bỏ qua khoảng trắng cuối file và báo lỗi nếu còn dữ liệu sau T38.
task automatic close_wave(input int fd);
    string extra;
    int fields;

    fields = $fscanf(fd, "%s", extra);
    check(fields != 1 && $feof(fd), "Còn dữ liệu sau T38 hoặc lỗi khi đọc cuối file");

    $fclose(fd);
    $display("[Định thời] Khớp 41/41 mốc từ T-2 đến T38.");
endtask
