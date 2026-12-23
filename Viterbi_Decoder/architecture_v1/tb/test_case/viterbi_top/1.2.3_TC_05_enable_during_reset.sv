task automatic run_TC_05_enable_during_reset;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b0;
    tb.viterbi_enable = 1'b1;
    tb.input_data = 16'hF3E2;
    repeat (3) @(posedge tb.clk);
    #1;
    if (dut_top.eu.busy !== 1'b0 || tb.output_done !== 1'b0 ||
        tb.output_data !== 8'h00) begin
      errors = errors + 1;
      $display("LOI enable bi nhan trong reset");
    end
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    tb.viterbi_enable = 1'b0;
    check_idle(30, errors);
    send_top_frame(16'hF3E2, 8'hCA, errors);
    check_result("TC_05_enable_during_reset", errors);
  end
endtask
