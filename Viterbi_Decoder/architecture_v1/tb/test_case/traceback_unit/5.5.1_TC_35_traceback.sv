task automatic run_TC_35_traceback;
  integer errors, index;
  reg [3:0] reverse_dec [0:7];
  begin
    errors = 0;
    reverse_dec[0]=4'b0000; reverse_dec[1]=4'b0000;
    reverse_dec[2]=4'b1111; reverse_dec[3]=4'b1000;
    reverse_dec[4]=4'b1101; reverse_dec[5]=4'b0001;
    reverse_dec[6]=4'b0010; reverse_dec[7]=4'b0000;
    repeat (2) @(posedge tb.clk);
    #1;
    if (tb.tbu_o_data !== 0 || tb.tbu_o_done !== 0) errors = errors + 1;
    @(negedge tb.clk);
    tb.tbu_rstn = 1'b1;
    tb.tbu_i_memory_done = 1'b1;
    tb.tbu_i_slt_node = 2'b01;
    tb.tbu_i_back_decisions = reverse_dec[7];
    @(posedge tb.clk);
    #1;
    if (tb.tbu_o_done !== 1'b0) errors = errors + 1;
    for (index = 6; index >= 0; index = index - 1) begin
      @(negedge tb.clk);
      tb.tbu_i_memory_done = 1'b0;
      tb.tbu_i_back_decisions = reverse_dec[index];
      @(posedge tb.clk);
      #1;
      if (index == 0) begin
        if (tb.tbu_o_done !== 1'b1 || tb.tbu_o_data !== 8'hCA)
          errors = errors + 1;
      end else if (tb.tbu_o_done !== 1'b0) errors = errors + 1;
    end
    @(posedge tb.clk);
    #1;
    if (tb.tbu_o_done !== 1'b0) errors = errors + 1;
    check_result("TC_35_traceback", errors);
  end
endtask
