# Bộ giải mã Viterbi

## 1. Cấu trúc thư mục

Cây dưới đây liệt kê các thư mục và file chính. Các thư mục có cùng cấu trúc được mở rộng ở một nhánh đại diện.

```text
viterbi_project/
├── README.md                          # Hướng dẫn mô phỏng và tra cứu kết quả
├── constraints/                       # File SDC của Top và 5 file SDC riêng cho các macro
│   └── constraints.sdc                # Clock và ràng buộc I/O của Top
├── cov_store/                         # Dữ liệu coverage và báo cáo văn bản
│   ├── round1/                        # Kết quả QuestaSim vòng 1
│   ├── round2/                        # Kết quả QuestaSim vòng 2
│   │   ├── top/                       # UCDB của Top theo testcase và sau khi gộp
│   │   ├── unit/                      # UCDB riêng cho từng khối RTL
│   │   └── reports/                   # Tổng hợp, chi tiết và các mục chưa phủ
│   └── vplan01/xcelium/               # Dữ liệu coverage của Xcelium
├── coverage_html/                     # Báo cáo coverage mở bằng trình duyệt
│   ├── round1/                        # Báo cáo vòng 1, cùng cấu trúc với vòng 2
│   └── round2/                        # Báo cáo vòng 2
│       ├── TC01/ … TC09/              # Mỗi testcase có một trang index.html
│       ├── top_normal/                # Báo cáo Top gộp từ TC01, TC02 và TC03
│       └── with_defaults/             # Báo cáo Top có thêm TC09
├── data/                              # Dữ liệu cho testbench
│   ├── input.txt                      # Các frame đầu vào
│   ├── output.txt                     # Kết quả giải mã kỳ vọng
│   └── spec_waveform/                 # Waveform tham chiếu của Top và 5 khối
├── docs/                              # Tài liệu thiết kế và kiểm thử
│   ├── Viterbi_Vplan.xlsx             # Kế hoạch kiểm thử
│   └── timing_diagram/                # Sáu bảng tín hiệu theo chu kỳ ở dạng CSV
├── lef/                               # LEF công nghệ, standard cell và physical cell
├── lib/                               # Liberty SKY130 cho ba góc SS, TT và FF
├── qrc/                               # qrcTechFile_RCgen để trích xuất RC đường dây
├── rtl/                               # Mã Verilog của bộ giải mã
│   ├── files.f                        # Danh sách file RTL để biên dịch
│   ├── viterbi_top.v                  # Kết nối 5 khối thành bộ giải mã
│   ├── viterbi_controller.v           # Điều khiển trạng thái, bước và pha xử lý
│   ├── frame_survivor_bank.v          # Lưu frame và quyết định chọn nhánh
│   ├── path_metric_bank.v             # Lưu và cập nhật path metric
│   ├── add_compare_select_unit.v      # Cộng, so sánh và chọn đường đi (ACS)
│   └── traceback_unit.v               # Truy vết để khôi phục dữ liệu đầu ra
├── sim/                               # Môi trường mô phỏng và đo coverage
│   ├── Makefile                       # Các lệnh chạy test, xem sóng và xuất báo cáo
│   ├── scripts/                       # Script Xcelium, QuestaSim và coverage
│   ├── logs/                          # Log từng đợt chạy và kết quả kiểm thử
│   └── waves/                         # Waveform và ảnh chụp tín hiệu
│       ├── round1/                    # Cơ sở dữ liệu SHM của TC01 đến TC09
│       └── images/                    # Ảnh waveform của Top và các khối
├── tb/                                # Testbench SystemVerilog
│   ├── tb_top/                        # Testbench chung, interface và mô hình tham chiếu
│   └── tests/                         # Chín kịch bản kiểm thử TC01 đến TC09
├── synthesis/                         # Tổng hợp logic bằng Cadence Genus
│   ├── synthesis.tcl                  # Điều phối tổng hợp 5 macro
│   ├── blocks/                        # Mỗi macro có một script genus.tcl
│   ├── outputs/                       # Netlist và SDC của 5 macro, Verilog và SDC Top
│   └── reports/                       # Area, power, timing, gates và QoR của từng macro
└── physical_design/                   # Layout phân cấp bằng Cadence Innovus
    ├── run_all.sh                     # Chạy layout 5 macro rồi tích hợp Top
    ├── scripts/                       # Cấu hình và các bước place and route
    │   ├── config.tcl                 # Thư viện, kích thước và tham số layout
    │   ├── mmmc.tcl                   # Khai báo các góc và chế độ phân tích timing
    │   ├── pnr_block.tcl              # Layout và xuất mô hình từng macro
    │   └── pnr_top.tcl                # Đặt macro, nối nguồn, tạo cây clock và đi dây
    ├── viterbi_controller/            # Layout và báo cáo của Controller
    ├── frame_survivor_bank/           # Layout và báo cáo của Frame/Survivor Bank
    ├── path_metric_bank/              # Layout và báo cáo của bộ lưu path metric
    ├── add_compare_select_unit/       # Layout và báo cáo của ACS
    ├── traceback_unit/                # Layout và báo cáo của khối truy vết
    ├── viterbi_top/                   # Checkpoint và dữ liệu layout Top
    │   ├── restore.tcl                # Mở lại Top trong Innovus
    │   ├── viterbi_top.enc            # File gọi lệnh khôi phục thiết kế
    │   ├── viterbi_top.enc.dat/       # Dữ liệu cần giữ nguyên để khôi phục Top
    │   └── viterbi_top.def            # Vị trí linh kiện và đường dây sau layout
    ├── viterbi_sdc.sdc                # Ràng buộc SDC cấp Top
    ├── viterbi_netlis.v               # Netlist Top sau layout
    ├── viterbi.gds                    # GDS Top còn tham chiếu các macro và cell thư viện
    └── reports/                       # PPA, DRC, kết nối và antenna của Top
        ├── summary.rpt                # Diện tích die, core và thống kê thiết kế
        ├── report_power_*.rpt         # Công suất ở SS, TT và FF
        ├── report_timing_setup_*.rpt  # Setup ở SS, TT và FF
        └── report_timing_hold_*.rpt   # Hold ở SS, TT và FF
```

## 2. Mô phỏng và coverage

**Chạy các lệnh trong mục 2 từ thư mục `sim/`.** Từ thư mục gốc `viterbi_project/`, chuyển vào môi trường mô phỏng bằng lệnh sau.

```bash
cd sim
```

[Makefile](sim/Makefile) gọi các script trong [sim/scripts/](sim/scripts/). Các script tự tạo `sim/work/` khi cần. Bản nộp giữ cả hai vòng coverage, log và waveform.

### 2.1. Xem kết quả có sẵn

| Mục đích | Lệnh hoặc file |
|---|---|
| Xem 9 kết quả Xcelium | [functional.txt](sim/logs/round1/xcelium/functional.txt) |
| Xem waveform TC04 bằng SimVision trên Linux | `make view RUN=round1 TEST=TC04` |
| Xem ảnh đã chụp | [waves/images/](sim/waves/images/) |
| Chọn báo cáo QuestaSim theo vòng và testcase | [Vòng 1](coverage_html/round1/) · [Vòng 2](coverage_html/round2/). Chọn thư mục testcase rồi mở `index.html`. |
| Mở báo cáo HTML trên PowerShell | `Start-Process ../coverage_html/round2/top_normal/index.html` |
| Mở HTML Top trên Linux | `make html RUN=round2` |
| Mở UCDB Top trên QuestaSim | `vsim -viewcov ../cov_store/round2/top/top_normal.ucdb` |
| Đọc nhanh kết quả Top | [totals.txt](cov_store/round2/reports/top_normal/totals.txt) |

Báo cáo tổng hợp vòng 2 gồm [Top](coverage_html/round2/top_normal/index.html) và [Top kèm các nhánh mặc định](coverage_html/round2/with_defaults/index.html). Giải nén trọn bộ trước khi mở HTML để trình duyệt đọc được ảnh, CSS và JavaScript.

### 2.2. Chạy mô phỏng và đo coverage

Dùng tên `RUN` mới cho mỗi đợt. Với QuestaSim, chọn lệnh tương ứng với hệ điều hành đang dùng.

| Mục đích | Lệnh |
|---|---|
| Linux · chạy TC01 trên Xcelium | `make test TEST=TC01 RUN=thu01` |
| Linux · chạy 9 bài và lưu SHM | `make xcelium RUN=thu02 WAVE=1` |
| Linux · chạy và đo coverage trên QuestaSim | `make questa RUN=thu03` |
| PowerShell · chạy và đo coverage trên QuestaSim | `vsim -c -do "do scripts/run_questa.do thu03"` |
| Linux · xem trước các thư mục sẽ xóa | `make clean RUN=thu03 DRY_RUN=1` |
| Linux · xóa đợt thu03 | `make clean RUN=thu03` |

Tính từ thư mục gốc, log và waveform mới nằm trong `sim/logs/<RUN>/` và `sim/waves/<RUN>/`. Các file UCDB nằm trong `cov_store/<RUN>/top/` hoặc `cov_store/<RUN>/unit/`. Xem báo cáo văn bản tại `cov_store/<RUN>/reports/` và báo cáo HTML tại `coverage_html/<RUN>/top_normal/index.html`.

## 3. Kết quả layout của 5 macro và `viterbi_top`

Báo cáo Top nằm trong [physical_design/reports/](physical_design/reports/). Mỗi macro có bộ báo cáo riêng trong `physical_design/<tên_macro>/reports/`.

| Cần xem | File hoặc thư mục |
| --- | --- |
| Netlist và SDC sau Genus | [synthesis/outputs/](synthesis/outputs/) |
| Diện tích, công suất, timing, số cổng và QoR của 5 macro sau Genus | [synthesis/reports/](synthesis/reports/) gồm 25 báo cáo, mỗi macro có 5 loại |
| Diện tích die và core sau layout | [summary.rpt](physical_design/reports/summary.rpt) ở các dòng `Total area of Chip` và `Total area of Core` |
| Diện tích các instance | [report_area.rpt](physical_design/reports/report_area.rpt) |
| Kiểm tra vật lý trong Innovus | [DRC](physical_design/reports/report_drc.rpt) · [Connectivity](physical_design/reports/report_connectivity.rpt) · [Antenna](physical_design/reports/report_antenna.rpt) |
| Dữ liệu layout Top | [GDS](physical_design/viterbi.gds) · [DEF](physical_design/viterbi_top/viterbi_top.def) · [Netlist sau layout](physical_design/viterbi_netlis.v) · [SDC](physical_design/viterbi_sdc.sdc) |

Thư mục `synthesis/blocks/` giữ script Genus của từng macro. Các báo cáo và đầu ra trùng nhau chỉ lưu trong hai thư mục tổng hợp của Genus. Các báo cáo trung gian cho placement, CTS và tối ưu định tuyến đã được lược khỏi bản nộp. Mỗi khối vẫn giữ bộ kiểm tra timing cuối của lần chạy layout trong `time_setup/` và `time_hold/`.

### 3.1. Kết quả của `viterbi_top`

| Hạng mục | Yêu cầu Spec | Kết quả `viterbi_top` | Đánh giá |
| :--- | :--- | :---: | :---: |
| **Netlist Genus và đầu vào PnR** | Khớp 100% | **5/5 netlist khớp tuyệt đối từng byte (`cmp -s` OK)** | **PASS** |
| **Hướng chân IO** | Input Trái — Output Phải | **19/19 Input Trái (`input_data[15:0]`, `clk`, `rstn`, `viterbi_enable`) — 9/9 Output Phải (`output_data[7:0]`, `output_done`)** | **PASS** |
| **Kích thước Die (W × H)** | Nhỏ nhất, gần vuông | **`82.34 × 78.20 µm`** (**`1.05 : 1`**) | **PASS** |
| **Diện tích Chip (Die Area)** | `≤ 7,000 µm²` | **`6,438.99 µm²`** | **PASS** |
| **Diện tích Core** | — | **`5,587.51 µm²`** | **PASS** |
| **Độ đối xứng khe hàng dưới** | Đều, gọn | **`pm ↔ acs = 3.22 µm` \| `acs ↔ controller = 3.22 µm`** *(đối xứng tuyệt đối)* | **PASS** |
| **Đi dây ngoài đai `VDD/VSS`** | Không đi dây dài ngoài/dọc đai | **`0` dây (`REAL_NON_STUB_RING_SIGNALS = 0`), `0` blockages** | **PASS** |
| **Setup tại 200 MHz** | Chu kỳ `5 ns`, slack ≥ 0 | SS `+0.455` · TT `+2.139` · FF `+2.640` ns | **PASS** |
| **Hold tại 200 MHz** | Slack ≥ 0 | SS `+0.962` · TT `+0.533` · FF `+0.339` ns | **PASS** |
| **Công suất tổng của Top** | ≤ 1.5 mW | SS `0.699420` · TT `0.923074` · FF `1.136654` mW | **PASS** |
| **DRC / Connectivity / Antenna** | 0 lỗi | Innovus báo 0 lỗi cho cả 5 macro và Top | **PASS** |

#### Cách đọc kết quả Top ngày 21/12/2026

Mỗi giá trị timing là slack nhỏ nhất trong 10 đường được báo cáo cho từng góc. Innovus ước tính công suất với chu kỳ 5 ns, mức hoạt động đầu vào và phần tử tuần tự đều bằng 0.2, không dùng file hoạt động mô phỏng.

#### Báo cáo Top theo góc hoạt động

| Góc | Công suất | Setup | Hold |
| --- | ---: | ---: | ---: |
| SS | [0.699420 mW](physical_design/reports/report_power_ss.rpt) | [+0.455 ns](physical_design/reports/report_timing_setup_ss.rpt) | [+0.962 ns](physical_design/reports/report_timing_hold_ss.rpt) |
| TT | [0.923074 mW](physical_design/reports/report_power_tt.rpt) | [+2.139 ns](physical_design/reports/report_timing_setup_tt.rpt) | [+0.533 ns](physical_design/reports/report_timing_hold_tt.rpt) |
| FF | [1.136654 mW](physical_design/reports/report_power_ff.rpt) | [+2.640 ns](physical_design/reports/report_timing_setup_ff.rpt) | [+0.339 ns](physical_design/reports/report_timing_hold_ff.rpt) |

[report_power.rpt](physical_design/reports/report_power.rpt) và [report_timing.rpt](physical_design/reports/report_timing.rpt) giữ tên mặc định cho power TT và setup TT. Để kiểm tra cả ba góc, dùng 9 liên kết trong bảng.

> **Phạm vi kết quả.** Chín báo cáo trên được xuất ngày 21/12/2026. [Setup](physical_design/reports/time_setup/) và [hold](physical_design/reports/time_hold/) dạng `.gz`, kết quả từng macro, script và Liberty đi kèm thuộc lần chạy trước. Chạy lại bằng script hiện có có thể cho kết quả khác. Khi chạy mới bằng [run_all.sh](physical_design/run_all.sh), Innovus ghi báo cáo Top vào `physical_design/runs/<tên_lần_chạy>/viterbi_top/reports/`.

### 3.2. Kết quả layout của 5 macro

| Hard Macro | Tọa độ X tại Top (µm) | Y (µm) | Hướng | Kích thước (W × H, µm) | Core / Chip (µm²) | Power TT (mW) | Setup / Hold WNS (ns) | DRC / Kết nối / Ant. |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| [`frame_survivor_bank`](physical_design/frame_survivor_bank/reports/) | `[3.68 .. 58.88]` | `40.38` | `MY` | **`55.20 × 35.88`** | `1,736.81` / `1,980.58` | `0.303` | `+1.584` / `+0.204` | **0 / 0 / 0** |
| [`traceback_unit`](physical_design/traceback_unit/reports/) | `[60.26 .. 78.66]` | `40.38` | `MY` | `18.40 × 35.88` | `518.00` / `660.19` | `0.108` | `+2.556` / `+0.226` | **0 / 0 / 0** |
| [`path_metric_bank`](physical_design/path_metric_bank/reports/) | `[3.68 .. 27.60]` | `1.84` | `MY` | `23.92 × 31.74` | `613.22` / `759.22` | `0.123` | `+2.559` / `+0.212` | **0 / 0 / 0** |
| [`add_compare_select_unit`](physical_design/add_compare_select_unit/reports/) | `[30.82 .. 46.92]` | `1.84` | `MY` | `16.10 × 31.74` | `386.59` / `511.01` | `0.054` | `+0.319` / `+3.181` | **0 / 0 / 0** |
| [`viterbi_controller`](physical_design/viterbi_controller/reports/) | `[50.14 .. 78.66]` | `1.84` | `R0` | **`28.52 × 31.74`** | `746.53` / `905.23` | `0.133` | `+2.368` / `+0.218` | **0 / 0 / 0** |
| **Tổng 5 Hard Macro** | — | — | — | — | **`4,001.15` / `4,816.23`** | — | — | **0 / 0 / 0** |

Innovus đã kiểm tra DRC, kết nối và antenna. Báo cáo `verifyConnectivity` chỉ kiểm tra kết nối. Bộ kết quả này chưa có báo cáo LVS độc lập. GDS Top vẫn tham chiếu các macro và cell thư viện. Chưa có GDS đã ghép đầy đủ.

### 3.3. Mở checkpoint bằng Innovus

Nếu đang ở `sim/`, chạy `cd ..` để trở về `viterbi_project/`. Sau khi nạp môi trường Cadence, mở Innovus từ thư mục gốc này. Trong cửa sổ lệnh Tcl của Innovus, chọn một dòng tương ứng với khối muốn mở.

| Khối | Lệnh trong Innovus |
| --- | --- |
| Top | `source physical_design/viterbi_top/restore.tcl` |
| Controller | `source physical_design/viterbi_controller/restore.tcl` |
| Frame và survivor | `source physical_design/frame_survivor_bank/restore.tcl` |
| Path metric | `source physical_design/path_metric_bank/restore.tcl` |
| ACS | `source physical_design/add_compare_select_unit/restore.tcl` |
| Traceback | `source physical_design/traceback_unit/restore.tcl` |

Giữ nguyên file `.enc`, thư mục `.enc.dat/` và `restore.tcl` của từng khối khi sao chép. Checkpoint được lưu bằng Innovus 18.10-p002_1.
