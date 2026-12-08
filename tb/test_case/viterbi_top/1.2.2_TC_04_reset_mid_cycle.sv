task automatic run_TC_04_reset_mid_cycle;
  integer errors;
  begin
    errors = 0;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    tb.input_data = 16'hF3E2;
    tb.viterbi_enable = 1'b1;
    @(posedge tb.clk);
    #1;
    tb.viterbi_enable = 1'b0;
    @(negedge tb.clk);
    #2;
    tb.rstn = 1'b0;
    #1;
    if (dut_top.eu.busy !== 1'b0 || tb.output_done !== 1'b0 ||
        tb.output_data !== 8'h00) begin
      errors = errors + 1;
      $display("LOI reset giua chu ky khong xoa trang thai ngay");
    end
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    send_top_frame(16'hF3E2, 8'hCA, errors);
    check_result("TC_04_reset_mid_cycle", errors);
  end
endtask
