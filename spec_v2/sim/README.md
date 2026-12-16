# Hướng dẫn chạy tool Questasim và Xcelium bằng Makefile

Các lệnh sau phải được chạy trong `sim/`. . Khi chạy lại cùng testcase, chọn tên `RUN` mới.

## Cấu trúc thư mục

| Đường dẫn | Nội dung |
|---|---|
| `Makefile`, `scripts/` | Lệnh và script mô phỏng |
| `log/<RUN>/xcelium/` | Log từng testcase và bảng tổng hợp `functional.txt`, `functional.csv` |
| `log/<RUN>/questa/` | Log mô phỏng và xuất coverage |
| `wave/<RUN>/` | Waveform `TCxx.shm` |
| `coverage/<RUN>/` | UCDB trong `top/`, `unit/`. Báo cáo TXT và HTML trong `reports/` |
| `work/<RUN>/` | Thư viện biên dịch và file tạm |

## Kiểm thử chức năng · Xcelium trên Linux

| Lệnh | Mục đích | Kết quả |
|---|---|---|
| `make test RUN=thu1 TEST=TC01` | Chạy TC01 | `log/thu1/xcelium/TC01.log` |
| `make xcelium RUN=thu2 WAVE=1` | Chạy TC01–TC09 và ghi waveform | `log/thu2/xcelium/`, `wave/thu2/` |
| `make view RUN=round1 TEST=TC04` | Xem waveform đã lưu trong SimVision | `wave/round1/TC04.shm` |

## Đo coverage · QuestaSim

Chọn một lệnh để chạy TC01–TC09. Kết quả lưu trong `coverage/round1/`.

| Hệ điều hành | Lệnh |
|---|---|
| Windows PowerShell | `vsim -c -do "do scripts/run_questa.do round1"` |
| Linux | `make questa RUN=round1` |

Báo cáo Top nằm trong `coverage/round1/reports/top_normal/`. Mở `html/index.html` hoặc `totals.txt`.
