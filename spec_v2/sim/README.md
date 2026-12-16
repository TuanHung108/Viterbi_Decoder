# Chạy mô phỏng trên Xcellium

Mọi lệnh bên dưới đều được chạy tại thư mục `sim/`. 

## 1. Chạy lần đầu

Kiểm tra môi trường Cadence và các lệnh trước khi chạy.

```bash
cd Viterbi_Verification_Rev3/sim
command -v make bash flock xrun imc simvision
```

Chạy lệnh `make help` để xem danh sách các lệnh script hỗ trợ chạy.
```bash
make help
```

Các công cụ sử dụng: 
- Xcelium dùng `xrun` để biên dịch và mô phỏng. 
- IMC dùng `imc` để đọc và gộp các báo cáo liên quan đến coverage. 
- SimVision dùng `simvision` để hiển thị waveform. 

Mỗi lần chạy cần thay đổi folder lưu kết quả bằng cách đặt tên folder mới và truyền vào tham số `RUN` để tránh trùng tên với các folder cũ.

```bash
make all RUN=round1
grep -HE '^\[(PASS|FAIL)\]' log/round1/TC*.log
less coverage/round1/reports/functional/summary.txt
```

Lệnh `make all` dừng ngay khi xuất hiện lỗi. Nếu tất cả Testcase chạy thành công, IMC gộp coverage của 3 TC01 - TC03, còn các TC04 - TC08 có báo cáo coverage riêng. 
Lệnh `make` không kèm tham số tương đương `make all` với tên tự động.

## 2. Cấu trúc thư mục

| Vị trí | Nội dung |
|---|---|
| `rtl/` | Các module Verilog và danh sách `files.f`. |
| `data/input.txt` và `data/output.txt` | Khung mã 16 bit và dữ liệu chuẩn 8 bit để chạy cho TC01. |
| `data/spec_waveform/` | Chứa giá trị các tín hiệu theo từng chu kỳ của ví dụ trong Spec để so sánh khi chạy sim. CSV để đọc theo tên cột. TXT chứa cùng ví dụ, ở dạng bit để testbench đọc được cả giá trị X. |
| `tb/` | Chứa interface, tb_top.sv, mô hình tham chiếu và các kịch bản kiểm thử (`tb/test_case/`). |
| `sim/Makefile` và `sim/scripts/` | Các lệnh chạy, cấu hình coverage và script hỗ trợ. |
| `sim/log/<RUN>/` | Lưu log sau khi chạy mỗi Testcase `TCxx.log` và log xuất báo cáo `imc_<tên>.log`. |
| `sim/wave/<RUN>/` | Waveform khi chạy mô phỏng `TCxx.shm`. |
| `sim/coverage/<RUN>/` | Các báo cáo coverage. |
| `sim/work/<RUN>/` | Thư mục biên dịch riêng cho từng Testcase, log compile của xrun và thư mục làm việc của IMC. |

**Lưu ý**: 
- `RUN` là tên của thư mục lưu các kết quả của 1 lần chạy mô phỏng. 
- Dùng chữ không dấu, chữ số, dấu gạch ngang hoặc gạch dưới. 
- Có thể chạy nhiều Testcase khác nhau trong cùng một `RUN`. 
- Để chạy lại **cùng một testcase**, chọn RUN mới, bỏ RUN để tự đặt tên, hoặc xóa folder cũ theo mục 7. Khi xem lại kết quả, dùng đúng tên RUN đã lưu.

Trong `scripts/`, `run_test.sh` gọi Xcelium, `wave.tcl` ghi SHM, `coverage.ccf` cấu hình phép đo. Cặp `coverage.sh` và `coverage.tcl` điều khiển IMC. `clean.sh` dọn kết quả, còn `common.sh` chứa các hàm kiểm tra dùng chung.

## 3. Phạm vi và testcase

TC01 kiểm tra đúng bộ 1.025 dòng đã cấp. Có 1.024 trường hợp khác nhau và một dòng lặp. Phạm vi này không bao gồm mọi khung 16 bit.

| Testcase | Nội dung |
|---|---|
| TC01 | `TC01_input_file.sv` đọc hai file, kiểm tra đủ 64 từ mã × 16 vị trí lỗi và đối chiếu từng khung với DUT. |
| TC02 | Kiểm tra nhận khung, yêu cầu khi bận, reset trong lúc xử lý và khung kế tiếp. |
| TC03 | Kiểm tra ví dụ của Top, đầu vào 0x3117 và kết quả 0x6C tại T37. |
| TC04 (controller) | Kiểm tra trạng thái, bộ đếm, pha, tín hiệu điều khiển và xung hoàn tất. |
| TC05 (frame_survivor_bank) | Kiểm tra nạp khung, đọc và ghi quyết định, thứ tự ưu tiên khi ghi cùng lúc nạp. |
| TC06 (metric_bank) | Kiểm tra luân chuyển và giữ PM ở cả bốn pha. |
| TC07 (acs) | Kiểm tra ACS bằng ví dụ định thời và 2.048 tổ hợp nhị phân tại cổng của riêng ACS. |
| TC08 (traceback) | Kiểm tra truy vết, dịch dữ liệu, khởi tạo và reset. |
| TC09 | Tùy chọn. Ép `state=11` và `cur=X` để kiểm tra nhánh mặc định. |


## 4. Hướng dẫn chạy sim

| Lệnh | Tác dụng |
|---|---|
| `make test TEST=TC01` | Chạy một testcase, tự đặt tên RUN. Nếu bỏ TEST thì dùng TC01. |
| `make test TEST=TC01 RUN=chi_tiet DETAIL=1` | In từng dòng, giá trị vào, giá trị cần có và kết quả tại T37. TC02 dùng DETAIL để in từng vị trí reset. |
| `make test TEST=TC02 RUN=nhanh TXT=0` | Thu dữ liệu coverage và tạm bỏ bước xuất TXT riêng. |
| `make top RUN=nhom1` | Chạy TC01–TC03. |
| `make units RUN=nhom1` | Chạy TC04–TC08. Có thể dùng chung tên với lệnh ngay trên. |
| `make regression RUN=nhom2` | Chạy TC01–TC08, chưa gộp kết quả Top. |
| `make all RUN=nhom3` | Chạy TC01–TC08 rồi gộp báo cáo Top. `TXT=0` chỉ tắt xuất TXT từng testcase. |

Mở `log/<RUN>/TCxx.log` để xem lại nội dung hiển thị trên terminal.

## 5. Xem waveform

### 5.1. Lưu waveform của một testcase

```bash
make wave TEST=TC04 RUN=wave01
```

Hoặc sử dụng lệnh chạy simulation với tùy chọn `WAVE=1`.

```bash
make test TEST=TC04 RUN=wave01 WAVE=1
```

Waveform sau khi chạy được lưu tại `wave/wave01/TC04.shm`.

### 5.2. Lưu waveform của nhiều testcase

| Lệnh | Testcase |
|---|---|
| `make top RUN=wave02 WAVE=1` | TC01, TC02, TC03 |
| `make units RUN=wave03 WAVE=1` | TC04, TC05, TC06, TC07, TC08 |
| `make regression RUN=wave04 WAVE=1` | TC01 đến TC08 |
| `make defaults RUN=wave04 WAVE=1` | TC09 |


### 5.3. Xem waveform bằng SimVision

```bash
make view TEST=TC04 RUN=wave01
```

Hoặc mở trực tiếp bằng lệnh:

```bash
simvision wave/wave01/TC04.shm
```

## 6. Báo cáo Coverage

IMC đọc dữ liệu UCD cùng mô hình UCM do Xcelium tạo. Giữ nguyên cả thư mục chứa chúng. 
Có thể dùng `less` hoặc trình soạn thảo để xem hai báo cáo do IMC xuất. `summary.txt` là bản tổng hợp, `detail.txt` là bản chi tiết. Các tên chỉ tiêu và số liệu giữ nguyên theo IMC.

| Trường hợp | Lệnh |
|---|---|
| Xuất lại TXT của một testcase có dữ liệu sẵn | `make report RUN=thu1 TEST=TC01` |
| Xem coverage của một testcase trong IMC | `make imc RUN=thu1 TEST=TC01` |
| Gộp Top sau khi chạy `make top` hoặc `make regression` | `make coverage RUN=nhom1` |
| Đọc lại bản đã gộp và xuất TXT | `make report RUN=round1` |
| Mở bản gộp chức năng bằng IMC | `make imc RUN=round1` |
| Chạy riêng nhánh mặc định | `make defaults RUN=round1` |
| Gộp thêm TC09 sau khi chạy lệnh trên | `make coverage RUN=round1 MODE=with_defaults` |
| Xem bản có TC09 trong IMC | `make imc RUN=round1 MODE=with_defaults` |


| Dữ liệu | Thư mục cơ sở dữ liệu dưới `coverage/<RUN>/` | Thư mục chứa hai file TXT |
|---|---|---|
| TC01–03, TC09 | `top/scope/TCxx/` | `reports/TCxx/` |
| TC04–08 | `unit/TCxx/scope/TCxx/` | `reports/TCxx/` |
| TC01 + TC02 + TC03 | `top/scope/merged_functional/` | `reports/functional/` |
| TC01 + TC02 + TC03 + TC09 | `top/scope/merged_with_defaults/` | `reports/with_defaults/` |

Ví dụ sau khi chạy `make all RUN=round1` thành công với IMC.

```bash
less coverage/round1/reports/TC01/summary.txt
less coverage/round1/reports/functional/detail.txt
```

## 7. Xóa thư mục kết quả đã lưu

```bash
make clean RUN=thu1 DRY_RUN=1
make clean RUN=thu1
```

Lệnh đầu chỉ liệt kê đường dẫn và các folder có trong thu1. Lệnh thứ hai xóa toàn bộ `log/thu1`, `work/thu1`, `wave/thu1` và `coverage/thu1` nếu có. 
Tất cả testcase thuộc RUN đó đều bị xóa.