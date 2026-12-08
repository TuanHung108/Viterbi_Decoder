task automatic run_TC_20_multi_bit_error;
  integer errors, kind, sample, first_bit, second_bit, third_bit;
  reg [15:0] encoded, noisy;
  reg [7:0] message, expected;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (kind = 2; kind <= 3; kind = kind + 1) begin
      for (sample = 0; sample < 2000; sample = sample + 1) begin
        message = $urandom;
        encoded = encode_msg(message);
        first_bit = $urandom_range(0, 15);
        second_bit = $urandom_range(0, 15);
        while (second_bit == first_bit)
          second_bit = $urandom_range(0, 15);
        noisy = encoded ^ (16'h0001 << first_bit) ^ (16'h0001 << second_bit);
        if (kind == 3) begin
          third_bit = $urandom_range(0, 15);
          while (third_bit == first_bit || third_bit == second_bit)
            third_bit = $urandom_range(0, 15);
          noisy = noisy ^ (16'h0001 << third_bit);
        end
        expected = ref_decode(noisy);
        send_top_frame(noisy, expected, errors);
      end
    end
    check_result("TC_20_multi_bit_error", errors);
  end
endtask
