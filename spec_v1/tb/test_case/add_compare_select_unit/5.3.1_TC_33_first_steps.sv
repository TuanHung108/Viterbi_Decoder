task automatic run_TC_33_first_steps;
  integer errors, index;
  reg [1:0] pairs [0:1];
  begin
    errors = 0;
    pairs[0] = 2'b11;
    pairs[1] = 2'b11;
    dut_acsu.pm00 = $urandom;
    dut_acsu.pm01 = $urandom;
    dut_acsu.pm10 = $urandom;
    dut_acsu.pm11 = $urandom;
    dut_acsu.i_sof_d = 1'b0;
    for (index = 0; index < 2; index = index + 1) begin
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
           tb.acsu_o_dec_10, tb.acsu_o_dec_11} !== 4'b0000) begin
        errors = errors + 1;
        $display("LOI TC_33 quyet dinh buoc dau %0d", index + 1);
      end
      @(posedge tb.clk);
    end
    check_result("TC_33_first_steps", errors);
  end
endtask
