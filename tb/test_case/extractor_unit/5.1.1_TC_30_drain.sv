task automatic run_TC_30_drain;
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
    repeat (8) begin
      @(posedge tb.clk);
      #1;
    end
    for (index = 1; index <= 5; index = index + 1) begin
      if (tb.eu_o_valid !== 1'b0 || tb.eu_o_sof !== 1'b0 ||
          tb.eu_o_pair !== 2'b00) begin
        errors = errors + 1;
        $display("LOI TC_30 drain chu ky %0d", index);
      end
      @(posedge tb.clk);
      #1;
    end
    if (dut_eu.busy !== 1'b0) errors = errors + 1;

    @(negedge tb.clk);
    dut_eu.busy = 1'b1;
    dut_eu.count = 4'd13;
    @(posedge tb.clk);
    #1;
    if (dut_eu.busy !== 1'b1 || tb.eu_o_valid !== 1'b0 ||
        tb.eu_o_pair !== 2'b00) errors = errors + 1;
    @(negedge tb.clk);
    dut_eu.busy = 1'b0;
    dut_eu.count = 4'bxxxx;
    #1;
    if (dut_eu.pair_sel !== 2'b00 || tb.eu_o_valid !== 1'b0 ||
        tb.eu_o_pair !== 2'b00) errors = errors + 1;
    check_result("TC_30_drain", errors);
  end
endtask
