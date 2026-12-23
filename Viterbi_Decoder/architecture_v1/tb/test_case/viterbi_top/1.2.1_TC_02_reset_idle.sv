task automatic run_TC_02_reset_idle;
  integer errors;
  begin
    errors = 0;
    repeat (2) @(posedge tb.clk);
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    check_idle(2, errors);

    @(negedge tb.clk);
    tb.rstn = 1'b0;
    #1;
    if (tb.output_data !== 8'h00 || tb.output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI reset idle khong xoa output ngay lap tuc");
    end
    @(negedge tb.clk);
    tb.rstn = 1'b1;
    send_top_frame(16'hF3E2, 8'hCA, errors);
    check_result("TC_02_reset_idle", errors);
  end
endtask
