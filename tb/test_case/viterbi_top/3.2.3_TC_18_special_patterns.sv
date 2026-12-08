task automatic run_TC_18_special_patterns;
  integer errors, index;
  reg [7:0] messages [0:7];
  begin
    errors = 0;
    messages[0] = 8'h00;
    messages[1] = 8'hFF;
    messages[2] = 8'hAA;
    messages[3] = 8'h55;
    messages[4] = 8'h80;
    messages[5] = 8'h01;
    messages[6] = 8'h0F;
    messages[7] = 8'hF0;
    tb.rstn = 1'b1;
    for (index = 0; index < 8; index = index + 1)
      send_top_frame(encode_msg(messages[index]), messages[index], errors);
    check_result("TC_18_special_patterns", errors);
  end
endtask
