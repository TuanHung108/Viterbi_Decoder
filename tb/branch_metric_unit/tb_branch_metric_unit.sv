`timescale 1ns/1ps

module tb_branch_metric_unit;

  reg [1:0] i_pair = 2'b00;
  wire [1:0] o_bm00, o_bm01, o_bm10, o_bm11;
  reg [1:0] all_pairs [0:3];
  reg [1:0] pairs [0:7];
  reg [1:0] expected [0:3];
  integer errors = 0;
  integer i;

  branch_metric_unit dut (
    .i_pair(i_pair),
    .o_bm00(o_bm00),
    .o_bm01(o_bm01),
    .o_bm10(o_bm10),
    .o_bm11(o_bm11)
  );

  task automatic check_pair(input [1:0] pair_value);
    begin
      i_pair = pair_value;
      #1;
      case (pair_value)
        2'b00: begin expected[0] = 0; expected[1] = 1; expected[2] = 1; expected[3] = 2; end
        2'b01: begin expected[0] = 1; expected[1] = 0; expected[2] = 2; expected[3] = 1; end
        2'b10: begin expected[0] = 1; expected[1] = 2; expected[2] = 0; expected[3] = 1; end
        2'b11: begin expected[0] = 2; expected[1] = 1; expected[2] = 1; expected[3] = 0; end
      endcase
      if ({o_bm00, o_bm01, o_bm10, o_bm11} !==
          {expected[0], expected[1], expected[2], expected[3]}) begin
        errors = errors + 1;
        $display("LOI BM pair=%b: nhan %0d,%0d,%0d,%0d; mong doi %0d,%0d,%0d,%0d",
                 pair_value, o_bm00, o_bm01, o_bm10, o_bm11,
                 expected[0], expected[1], expected[2], expected[3]);
      end
    end
  endtask

  initial begin
    all_pairs[0] = 2'b00;
    all_pairs[1] = 2'b01;
    all_pairs[2] = 2'b10;
    all_pairs[3] = 2'b11;
    for (i = 0; i < 4; i = i + 1) check_pair(all_pairs[i]);

    pairs[0] = 2'b11;
    pairs[1] = 2'b11;
    pairs[2] = 2'b00;
    pairs[3] = 2'b11;
    pairs[4] = 2'b11;
    pairs[5] = 2'b10;
    pairs[6] = 2'b00;
    pairs[7] = 2'b10;
    for (i = 0; i < 8; i = i + 1) check_pair(pairs[i]);

    $display("tb_branch_metric_unit F3E2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
