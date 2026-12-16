task automatic run_TC_28_bit_order;
  integer errors, bit_index;
  reg [7:0] message;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
      message = 8'h80 >> bit_index;
      send_top_frame(encode_msg(message), message, errors);
    end
    check_result("TC_28_bit_order", errors);
  end
endtask
