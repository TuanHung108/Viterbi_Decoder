task automatic run_TC_14_random_gap;
  integer errors, sent, received, gap;
  reg [7:0] expected;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    fork
      begin
        @(negedge tb.clk);
        for (sent = 0; sent < 1000; sent = sent + 1) begin
          tb.input_data = encode_msg(sent[7:0]);
          tb.viterbi_enable = 1'b1;
          @(posedge tb.clk);
          #1;
          @(negedge tb.clk);
          tb.viterbi_enable = 1'b0;
          if (sent < 999) begin
            gap = $urandom_range(14, 40);
            repeat (gap - 1) @(posedge tb.clk);
          end
        end
      end
      begin
        for (received = 0; received < 1000; received = received + 1) begin
          expected = received[7:0];
          wait_top_output(expected, 40, errors);
        end
      end
    join
    check_result("TC_14_random_gap", errors);
  end
endtask
