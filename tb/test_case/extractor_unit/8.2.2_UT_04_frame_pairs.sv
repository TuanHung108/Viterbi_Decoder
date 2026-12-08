task automatic run_UT_04_frame_pairs;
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
    for (index = 0; index < 8; index = index + 1) begin
      if (tb.eu_o_valid !== 1'b1 || tb.eu_o_pair !== expected[index] ||
          tb.eu_o_sof !== (index == 0)) errors = errors + 1;
      @(posedge tb.clk);
      #1;
    end
    check_result("UT_04_frame_pairs", errors);
  end
endtask
