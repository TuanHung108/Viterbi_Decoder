task automatic run_TC_24_latency_16;
  integer errors, cycle;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    @(negedge tb.clk);
    tb.input_data = 16'hF3E2;
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.viterbi_enable = 1'b0;
    for (cycle = 1; cycle <= 16; cycle = cycle + 1) begin
      @(posedge tb.clk);
      #1;
      if (cycle < 16 && tb.output_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI output_done xuat hien som tai T%0d", cycle);
      end
    end
    if (tb.output_done !== 1'b1 || tb.output_data !== 8'hCA) begin
      errors = errors + 1;
      $display("LOI latency T16 done=%b data=%02h", tb.output_done, tb.output_data);
    end
    @(posedge tb.clk);
    #1;
    if (tb.output_done !== 1'b0) errors = errors + 1;
    check_result("TC_24_latency_16", errors);
  end
endtask
