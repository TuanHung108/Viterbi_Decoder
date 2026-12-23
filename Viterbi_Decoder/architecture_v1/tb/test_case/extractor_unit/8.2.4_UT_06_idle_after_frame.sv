task automatic run_UT_06_idle_after_frame;
  integer errors, index;
  begin
    errors = 0;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.eu_rstn = 1'b1;
    tb.eu_input_data = 16'hF3E2;
    @(negedge tb.clk);
    tb.eu_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.eu_enable = 1'b0;
    repeat (8) @(posedge tb.clk);
    for (index = 0; index < 5; index = index + 1) begin
      @(posedge tb.clk);
      #1;
      if (tb.eu_o_valid !== 0 || tb.eu_o_sof !== 0 ||
          tb.eu_o_pair !== 2'b00) errors = errors + 1;
    end
    if (dut_eu.busy !== 0) errors = errors + 1;
    check_result("UT_06_idle_after_frame", errors);
  end
endtask
