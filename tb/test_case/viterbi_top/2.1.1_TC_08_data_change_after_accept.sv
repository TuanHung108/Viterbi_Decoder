task automatic run_TC_08_data_change_after_accept;
  integer errors, cycle, done_seen;
  begin
    errors = 0;
    done_seen = 0;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    @(negedge tb.clk);
    tb.input_data = 16'hF3E2;
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.viterbi_enable = 1'b0;

    for (cycle = 1; cycle <= 17; cycle = cycle + 1) begin
      @(posedge tb.clk);
      #1;
      tb.input_data = $urandom;
      if (tb.output_done === 1'b1) begin
        done_seen = 1;
        if (tb.output_data !== 8'hCA) begin
          errors = errors + 1;
          $display("LOI data doi sau T0: nhan %02h, mong doi CA", tb.output_data);
        end
      end
    end
    if (!done_seen) begin
      errors = errors + 1;
      $display("LOI khong nhan duoc output_done sau khi thay input_data");
    end
    check_result("TC_08_data_change_after_accept", errors);
  end
endtask
