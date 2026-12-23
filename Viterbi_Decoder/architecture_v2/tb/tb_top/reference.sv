// Mỗi hàng ứng với một bước Trellis. Bốn cột lần lượt là 00, 01, 10 và 11.
int old_pm [0:7][0:3];
int new_pm [0:7][0:3];
bit ref_dec [0:7][0:3];

// Với trạng thái nguồn {p, q} và bit vào u, tính cặp mã theo thứ tự 111, 101.
function automatic int branch_code(input int src, input int u);
    bit p, q;
    bit g111, g101;

    p = src[1];
    q = src[0];

    g111 = u[0] ^ p ^ q;
    g101 = u[0] ^ q;

    return {g111, g101};
endfunction

// Mỗi bit khác nhau giữa hai cặp mã làm khoảng cách Hamming tăng thêm 1.
function automatic int distance2(input int a, input int b);
    int difference;

    difference = a ^ b;
    return difference[1] + difference[0];
endfunction

// PM được lưu bằng 2 bit. Mọi giá trị lớn hơn 3 đều được đưa về 3.
function automatic int clip_pm(input int value);
    if (value > 3)
        return 3;

    return value;
endfunction

// Mã hóa từ bit 7 đến bit 0 để tạo khung thử cho TC02.
function automatic logic [15:0] encode(input logic [7:0] msg);
    logic [15:0] encoded_frame;
    int state;

    state = 0;

    for (int index = 7; index >= 0; index--) begin
        encoded_frame[2 * index +: 2] = branch_code(state, msg[index]);
        state = {msg[index], state[1]};
    end

    return encoded_frame;
endfunction

// Tính PM và quyết định theo từng trạng thái, độc lập với cách DUT luân chuyển thanh ghi.
task automatic build_trellis(input logic [15:0] rx);
    int received_pair;
    int input_bit;
    int source_a, source_b;
    int bm_a, bm_b;
    int pm_a, pm_b;

    // Khung bắt đầu ở trạng thái 00.
    old_pm[0][0] = 0;

    for (int state = 1; state < 4; state++) begin
        old_pm[0][state] = 3;
    end

    // Bước đầu tiên ứng với step = 0 và cặp mã rx[15:14].
    for (int step = 0; step < 8; step++) begin
        received_pair = rx[15 - 2 * step -: 2];

        for (int dest = 0; dest < 4; dest++) begin
            // Với đích {u, p}, hai trạng thái nguồn là {p, 0} và {p, 1}.
            input_bit = dest[1];
            source_a = {dest[0], 1'b0};
            source_b = {dest[0], 1'b1};

            bm_a = distance2(received_pair, branch_code(source_a, input_bit));
            bm_b = distance2(received_pair, branch_code(source_b, input_bit));

            // Ở bước đầu, ACS dùng PM nguồn A bằng 0 cho cả bốn pha.
            if (step == 0)
                pm_a = bm_a;
            else
                pm_a = clip_pm(old_pm[step][source_a] + bm_a);

            pm_b = clip_pm(old_pm[step][source_b] + bm_b);

            // Hai bước đầu chỉ chọn A. Từ bước 3, nếu bằng điểm thì vẫn chọn A.
            ref_dec[step][dest] = (step >= 2) && (pm_b < pm_a);

            if (ref_dec[step][dest])
                new_pm[step][dest] = pm_b;
            else
                new_pm[step][dest] = pm_a;
        end

        // Chỉ chuyển PM sang bước tiếp theo khi đã tính xong cả bốn trạng thái.
        if (step < 7) begin
            for (int state = 0; state < 4; state++) begin
                old_pm[step + 1][state] = new_pm[step][state];
            end
        end
    end
endtask

// rd_data[3:0] chứa quyết định của các trạng thái 00, 01, 10, 11.
// Bước 7 chỉ dùng hai quyết định đầu. Bước 8 chỉ dùng quyết định của trạng thái 00.
function automatic logic [3:0] decision_bus(input int step);
    logic [3:0] decisions;

    decisions = 4'b0000;

    if (step >= 2 && step <= 7)
        decisions[3] = ref_dec[step][0];

    if (step >= 2 && step <= 6)
        decisions[2] = ref_dec[step][1];

    if (step >= 2 && step <= 5) begin
        decisions[1] = ref_dec[step][2];
        decisions[0] = ref_dec[step][3];
    end

    return decisions;
endfunction
