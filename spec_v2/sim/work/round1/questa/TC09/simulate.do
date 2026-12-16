# Đăng ký lưu trước khi chạy vì $finish sẽ kết thúc phiên vsim.
onerror {quit -f -code 1}
onbreak {quit -f -code 1}
coverage save -onexit -instance $::env(VIT_DUT) -code $::env(VIT_CODES) -testname $::env(VIT_TC) result.ucdb
run -all
# Không có $finish hợp lệ nếu mô phỏng tự hết sự kiện ở đây.
quit -f -code 1
