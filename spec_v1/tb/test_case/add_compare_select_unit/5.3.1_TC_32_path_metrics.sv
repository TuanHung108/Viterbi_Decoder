task automatic run_TC_32_path_metrics;
  integer errors, index;
  reg [1:0] pairs [0:7];
  reg [3:0] expected [0:7];
  begin
    errors = 0;
    pairs[0]=2'b11; pairs[1]=2'b11; pairs[2]=2'b00; pairs[3]=2'b11;
    pairs[4]=2'b11; pairs[5]=2'b10; pairs[6]=2'b00; pairs[7]=2'b10;
    expected[0]=4'b0000; expected[1]=4'b0000;
    expected[2]=4'b1111; expected[3]=4'b1000;
    expected[4]=4'b1101; expected[5]=4'b0001;
    expected[6]=4'b0010; expected[7]=4'b0000;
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
      #1;
      if ({tb.acsu_o_dec_00, tb.acsu_o_dec_01,
           tb.acsu_o_dec_10, tb.acsu_o_dec_11} !== expected[index]) begin
        errors = errors + 1;
        $display("LOI TC_32 decision buoc %0d", index + 1);
      end
      @(posedge tb.clk);
    end
    @(negedge tb.clk);
    tb.acsu_i_valid = 1'b0;
    tb.acsu_i_sof = 1'b0;
    #1;
    if (dut_acsu.pm00 !== 5'd4 || dut_acsu.pm01 !== 5'd2 ||
        dut_acsu.pm10 !== 5'd4 || dut_acsu.pm11 !== 5'd4 ||
        tb.acsu_o_slt_node !== 2'b01) errors = errors + 1;
    check_result("TC_32_path_metrics", errors);
  end
endtask
