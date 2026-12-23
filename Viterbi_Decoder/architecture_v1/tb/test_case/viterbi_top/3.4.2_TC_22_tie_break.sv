task automatic run_TC_22_tie_break;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    send_top_frame(16'h0007, 8'h01, errors);
    send_top_frame(16'h0000, 8'h00, errors);
    send_top_frame(16'h0004, 8'h00, errors);
    send_top_frame(16'h0001, 8'h00, errors);
    send_top_frame(16'h000C, 8'h02, errors);
    send_top_frame(16'h0003, 8'h01, errors);
    send_top_frame(16'h0005, 8'h03, errors);
    check_result("TC_22_tie_break", errors);
  end
endtask
