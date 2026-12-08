task automatic run_TC_25_done_pulse_width;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    send_top_frame(16'hF3E2, 8'hCA, errors);
    check_result("TC_25_done_pulse_width", errors);
  end
endtask
