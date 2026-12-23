task automatic run_TC_03_reset_each_cycle;
  integer errors, cycle_no, step;
  begin
    errors = 0;
    for (cycle_no = 1; cycle_no <= 17; cycle_no = cycle_no + 1) begin
      tb.rstn = 1'b0;
      tb.viterbi_enable = 1'b0;
      repeat (2) @(posedge tb.clk);
      @(negedge tb.clk);
      tb.rstn = 1'b1;
      tb.input_data = 16'hF3E2;
      tb.viterbi_enable = 1'b1;
      @(posedge tb.clk);
      #1;
      tb.viterbi_enable = 1'b0;
      for (step = 0; step < cycle_no; step = step + 1) begin
        @(posedge tb.clk);
        #1;
      end
      tb.rstn = 1'b0;
      #1;
      if (tb.output_data !== 0 || tb.output_done !== 0 ||
          dut_top.eu.busy !== 0) begin
        errors = errors + 1;
        $display("LOI reset tai T%0d khong huy frame", cycle_no);
      end
      repeat (2) @(posedge tb.clk);
      @(negedge tb.clk);
      tb.rstn = 1'b1;
      check_idle(20, errors);
      send_top_frame(16'hF3E2, 8'hCA, errors);
    end
    check_result("TC_03_reset_each_cycle", errors);
  end
endtask
