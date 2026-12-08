task automatic run_UT_03_reset_enable;
  integer errors;
  begin
    errors = 0;
    tb.eu_rstn = 1'b0;
    tb.eu_enable = 1'b1;
    tb.eu_input_data = 16'hF3E2;
    repeat (2) @(posedge tb.clk);
    #1;
    if (tb.eu_o_valid !== 0 || tb.eu_o_sof !== 0 || tb.eu_o_pair !== 0 ||
        dut_eu.busy !== 0) errors = errors + 1;
    check_result("UT_03_reset_enable", errors);
  end
endtask
