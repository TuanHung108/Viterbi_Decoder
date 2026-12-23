task automatic run_UT_11_reset;
  integer errors;
  begin
    errors = 0;
    tb.tbu_rstn = 1'b0;
    repeat (2) @(posedge tb.clk);
    #1;
    if (tb.tbu_o_data !== 8'h00 || tb.tbu_o_done !== 1'b0)
      errors = errors + 1;
    check_result("UT_11_reset", errors);
  end
endtask
