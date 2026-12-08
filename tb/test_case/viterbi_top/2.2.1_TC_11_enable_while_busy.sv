task automatic run_TC_11_enable_while_busy;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    @(negedge tb.clk);
    tb.input_data = 16'hF3E2;
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    @(negedge tb.clk);
    tb.viterbi_enable = 1'b0;
    repeat (4) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.input_data = encode_msg(8'h35);
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    @(negedge tb.clk);
    tb.viterbi_enable = 1'b0;
    wait_top_output(8'hCA, 40, errors);
    check_idle(25, errors);
    check_result("TC_11_enable_while_busy", errors);
  end
endtask
