task automatic run_UT_02_f3e2_pairs;
  integer errors, index;
  reg [1:0] pairs [0:7];
  reg [7:0] expected [0:7];
  begin
    errors = 0;
    pairs[0]=2'b11; pairs[1]=2'b11; pairs[2]=2'b00; pairs[3]=2'b11;
    pairs[4]=2'b11; pairs[5]=2'b10; pairs[6]=2'b00; pairs[7]=2'b10;
    expected[0]=8'h94; expected[1]=8'h94; expected[2]=8'h16;
    expected[3]=8'h94; expected[4]=8'h94; expected[5]=8'h61;
    expected[6]=8'h16; expected[7]=8'h61;
    for (index = 0; index < 8; index = index + 1) begin
      tb.bmu_i_pair = pairs[index];
      #1;
      if ({tb.bmu_o_bm00, tb.bmu_o_bm01,
           tb.bmu_o_bm10, tb.bmu_o_bm11} !== expected[index]) begin
        errors = errors + 1;
        $display("LOI UT_02 pair index=%0d", index);
      end
    end
    check_result("UT_02_f3e2_pairs", errors);
  end
endtask
