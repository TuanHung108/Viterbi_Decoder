task automatic run_TC_10_enable_held_high;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    fork
      begin
        @(negedge tb.clk);
        tb.input_data = 16'hF3E2;
        tb.viterbi_enable = 1'b1;
        @(posedge tb.clk);
        #1;
        tb.input_data = encode_msg(8'h35);
        repeat (13) @(posedge tb.clk);
        @(posedge tb.clk);
        #1;
        @(negedge tb.clk);
        tb.viterbi_enable = 1'b0;
      end
      begin
        wait_top_output(8'hCA, 40, errors);
        wait_top_output(8'h35, 40, errors);
      end
    join
    check_idle(20, errors);
    check_result("TC_10_enable_held_high", errors);
  end
endtask
