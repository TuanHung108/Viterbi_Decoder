task automatic run_UT_05_busy_enable;
  integer errors, index;
  reg [1:0] expected [0:7];
  begin
    errors = 0;
    expected[0]=2'b11; expected[1]=2'b11; expected[2]=2'b00; expected[3]=2'b11;
    expected[4]=2'b11; expected[5]=2'b10; expected[6]=2'b00; expected[7]=2'b10;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.eu_rstn = 1'b1;
    tb.eu_input_data = 16'hF3E2;
    @(negedge tb.clk);
    tb.eu_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.eu_enable = 1'b0;
    if (tb.eu_o_valid !== 1'b1 || tb.eu_o_pair !== expected[0] ||
        tb.eu_o_sof !== 1'b1) errors = errors + 1;
    for (index = 1; index < 8; index = index + 1) begin
      @(posedge tb.clk);
      #1;
      if (tb.eu_o_valid !== 1'b1 || tb.eu_o_pair !== expected[index] ||
          tb.eu_o_sof !== 1'b0) errors = errors + 1;
      if (index == 2) begin
        @(negedge tb.clk);
        tb.eu_enable = 1'b1;
        tb.eu_input_data = 16'hFFFF;
        @(posedge tb.clk);
        #1;
        tb.eu_enable = 1'b0;
        if (tb.eu_o_valid !== 1'b1 || tb.eu_o_pair !== expected[3])
          errors = errors + 1;
        index = 3;
      end
    end
    check_result("UT_05_busy_enable", errors);
  end
endtask
