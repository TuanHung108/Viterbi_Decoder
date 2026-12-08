task automatic run_TC_07_sample_at_T0;
  integer errors;
  begin
    errors = 0;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    @(negedge tb.clk);
    tb.input_data = 16'hF3E2;
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.input_data = 16'h0000;
    @(negedge tb.clk);
    tb.viterbi_enable = 1'b0;
    wait_top_output(8'hCA, 40, errors);
    check_result("TC_07_sample_at_T0", errors);
  end
endtask
