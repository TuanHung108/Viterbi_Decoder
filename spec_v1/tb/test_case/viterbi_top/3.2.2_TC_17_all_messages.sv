task automatic run_TC_17_all_messages;
  integer errors, message;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (message = 0; message < 256; message = message + 1)
      send_top_frame(encode_msg(message[7:0]), message[7:0], errors);
    check_result("TC_17_all_messages", errors);
  end
endtask
