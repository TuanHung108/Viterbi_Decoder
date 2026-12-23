task automatic run_TC_09_one_done_per_frame;
  integer errors, frame;
  reg [7:0] message;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (frame = 0; frame < 8; frame = frame + 1) begin
      message = frame * 29;
      send_top_frame(encode_msg(message), message, errors);
    end
    check_idle(30, errors);
    check_result("TC_09_one_done_per_frame", errors);
  end
endtask
