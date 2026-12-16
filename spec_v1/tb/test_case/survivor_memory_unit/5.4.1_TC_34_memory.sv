task automatic run_TC_34_memory;
  integer errors, index;
  reg [3:0] decisions [0:7];
  begin
    errors = 0;
    decisions[0]=4'b0000; decisions[1]=4'b0000;
    decisions[2]=4'b1111; decisions[3]=4'b1000;
    decisions[4]=4'b1101; decisions[5]=4'b0001;
    decisions[6]=4'b0010; decisions[7]=4'b0000;
    tb.smu_i_valid = 1'b1;
    tb.smu_i_sof = 1'b1;
    tb.smu_i_decisions = 4'b1111;
    repeat (2) @(posedge tb.clk);
    #1;
    if (dut_smu.k !== 0 || dut_smu.read_mode !== 0 ||
        tb.smu_o_memory_done !== 0 || tb.smu_o_back_decisions !== 0)
      errors = errors + 1;
    @(negedge tb.clk);
    tb.smu_rstn = 1'b1;
    tb.smu_i_valid = 1'b0;
    tb.smu_i_sof = 1'b0;
    for (index = 0; index < 8; index = index + 1) begin
      @(negedge tb.clk);
      tb.smu_i_valid = 1'b1;
      tb.smu_i_sof = (index == 0);
      tb.smu_i_decisions = decisions[index];
      @(posedge tb.clk);
      #1;
      if (tb.smu_o_memory_done !== (index == 7)) begin
        errors = errors + 1;
        $display("LOI TC_34 memory_done tai write %0d", index + 1);
      end
    end
    tb.smu_i_valid = 1'b0;
    tb.smu_i_sof = 1'b0;
    if (tb.smu_o_back_decisions !== decisions[7]) errors = errors + 1;
    for (index = 1; index <= 5; index = index + 1) begin
      @(posedge tb.clk);
      #1;
      if (tb.smu_o_back_decisions !== decisions[7-index] ||
          tb.smu_o_memory_done !== 1'b0) errors = errors + 1;
    end
    @(posedge tb.clk);
    #1;
    if (tb.smu_o_back_decisions !== 4'b0) errors = errors + 1;
    @(negedge tb.clk);
    dut_smu.read_mode = 1'b1;
    dut_smu.k = 3'd6;
    #1;
    if (tb.smu_o_back_decisions !== 4'b0) errors = errors + 1;
    check_result("TC_34_memory", errors);
  end
endtask
