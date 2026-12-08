task automatic run_UT_01_all_pairs;
  integer errors, pair_value;
  reg [7:0] expected;
  begin
    errors = 0;
    for (pair_value = 0; pair_value < 4; pair_value = pair_value + 1) begin
      tb.bmu_i_pair = pair_value[1:0];
      #1;
      case (pair_value)
        0: expected = {2'd0, 2'd1, 2'd1, 2'd2};
        1: expected = {2'd1, 2'd0, 2'd2, 2'd1};
        2: expected = {2'd1, 2'd2, 2'd0, 2'd1};
        default: expected = {2'd2, 2'd1, 2'd1, 2'd0};
      endcase
      if ({tb.bmu_o_bm00, tb.bmu_o_bm01, tb.bmu_o_bm10, tb.bmu_o_bm11}
          !== expected) errors = errors + 1;
    end
    check_result("UT_01_all_pairs", errors);
  end
endtask
