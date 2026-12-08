task automatic run_UT_09_write_done;
  integer errors, index;
  begin
    errors = 0;
    tb.smu_i_valid = 1'b1;
    tb.smu_i_sof = 1'b1;
    tb.smu_i_decisions = 4'b1111;
    repeat (2) @(posedge tb.clk);
    #1;
    if (dut_smu.k !== 0 || tb.smu_o_memory_done !== 0) errors = errors + 1;
    @(negedge tb.clk);
    tb.smu_rstn = 1'b1;
    for (index = 0; index < 8; index = index + 1) begin
      @(negedge tb.clk);
      tb.smu_i_valid = 1'b1;
      tb.smu_i_sof = (index == 0);
      tb.smu_i_decisions = index;
      @(posedge tb.clk);
      #1;
      if (tb.smu_o_memory_done !== (index == 7)) errors = errors + 1;
    end
    check_result("UT_09_write_done", errors);
  end
endtask
