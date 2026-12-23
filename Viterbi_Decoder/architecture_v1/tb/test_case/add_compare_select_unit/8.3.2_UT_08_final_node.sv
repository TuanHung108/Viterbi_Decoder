task automatic run_UT_08_final_node;
  integer errors, index;
  reg [1:0] pairs [0:7];
  begin
    errors = 0;
    pairs[0]=2'b11; pairs[1]=2'b11; pairs[2]=2'b00; pairs[3]=2'b11;
    pairs[4]=2'b11; pairs[5]=2'b10; pairs[6]=2'b00; pairs[7]=2'b10;
    dut_acsu.pm00=0; dut_acsu.pm01=23; dut_acsu.pm10=23; dut_acsu.pm11=23;
    dut_acsu.i_sof_d=0;
    for (index = 0; index < 8; index = index + 1) begin
      @(negedge tb.clk);
      tb.bmu_i_pair = pairs[index];
      #1;
      tb.acsu_i_bm00 = tb.bmu_o_bm00;
      tb.acsu_i_bm01 = tb.bmu_o_bm01;
      tb.acsu_i_bm10 = tb.bmu_o_bm10;
      tb.acsu_i_bm11 = tb.bmu_o_bm11;
      tb.acsu_i_valid = 1'b1;
      tb.acsu_i_sof = (index == 0);
      @(posedge tb.clk);
    end
    #1;
    if (tb.acsu_o_slt_node !== 2'b01) errors = errors + 1;
    check_result("UT_08_final_node", errors);
  end
endtask
