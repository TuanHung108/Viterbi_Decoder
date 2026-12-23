task automatic run_UT_12_decode_done;
  integer errors, index;
  reg [3:0] reverse_dec [0:7];
  begin
    errors = 0;
    reverse_dec[0]=4'b0000; reverse_dec[1]=4'b0000;
    reverse_dec[2]=4'b1111; reverse_dec[3]=4'b1000;
    reverse_dec[4]=4'b1101; reverse_dec[5]=4'b0001;
    reverse_dec[6]=4'b0010; reverse_dec[7]=4'b0000;
    @(negedge tb.clk);
    tb.tbu_rstn = 1'b1;
    tb.tbu_i_memory_done = 1'b1;
    tb.tbu_i_slt_node = 2'b01;
    tb.tbu_i_back_decisions = reverse_dec[7];
    @(posedge tb.clk);
    for (index = 6; index >= 0; index = index - 1) begin
      @(negedge tb.clk);
      tb.tbu_i_memory_done = 1'b0;
      tb.tbu_i_back_decisions = reverse_dec[index];
      @(posedge tb.clk);
      #1;
    end
    if (tb.tbu_o_done !== 1'b1 || tb.tbu_o_data !== 8'hCA) errors = errors + 1;
    @(posedge tb.clk);
    #1;
    if (tb.tbu_o_done !== 1'b0) errors = errors + 1;
    check_result("UT_12_decode_done", errors);
  end
endtask
