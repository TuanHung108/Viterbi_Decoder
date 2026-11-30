`timescale 1ns/1ps

module tb_add_compare_select_unit;

  reg clk = 1'b0;
  reg i_valid = 1'b0;
  reg i_sof = 1'b0;
  reg [1:0] i_pair = 2'b00;
  wire [1:0] i_bm00, i_bm01, i_bm10, i_bm11;
  wire o_dec_00, o_dec_01, o_dec_10, o_dec_11;
  wire o_valid, o_sof;
  wire [1:0] o_slt_node;

  reg [1:0] pairs [0:7];
  reg [3:0] expected_dec [0:7];
  integer errors = 0;
  integer i;

  branch_metric_unit bmu (
    .i_pair(i_pair),
    .o_bm00(i_bm00),
    .o_bm01(i_bm01),
    .o_bm10(i_bm10),
    .o_bm11(i_bm11)
  );

  add_compare_select_unit dut (
    .clk(clk),
    .i_valid(i_valid),
    .i_sof(i_sof),
    .i_bm00(i_bm00),
    .i_bm01(i_bm01),
    .i_bm10(i_bm10),
    .i_bm11(i_bm11),
    .o_dec_00(o_dec_00),
    .o_dec_01(o_dec_01),
    .o_dec_10(o_dec_10),
    .o_dec_11(o_dec_11),
    .o_valid(o_valid),
    .o_sof(o_sof),
    .o_slt_node(o_slt_node)
  );

  always #5 clk = ~clk;

  initial begin
    // ACSU không có reset, đặt metric đầu để test chạy lặp lại được.
    dut.pm00 = 5'd0;
    dut.pm01 = 5'd23;
    dut.pm10 = 5'd23;
    dut.pm11 = 5'd23;
    dut.i_sof_d = 1'b0;

    pairs[0] = 2'b11; pairs[1] = 2'b11;
    pairs[2] = 2'b00; pairs[3] = 2'b11;
    pairs[4] = 2'b11; pairs[5] = 2'b10;
    pairs[6] = 2'b00; pairs[7] = 2'b10;

    expected_dec[0] = 4'b0000;
    expected_dec[1] = 4'b0000;
    expected_dec[2] = 4'b1111;
    expected_dec[3] = 4'b1000;
    expected_dec[4] = 4'b1101;
    expected_dec[5] = 4'b0001;
    expected_dec[6] = 4'b0010;
    expected_dec[7] = 4'b0000;

    for (i = 0; i < 8; i = i + 1) begin
      @(negedge clk);
      i_pair = pairs[i];
      i_valid = 1'b1;
      i_sof = (i == 0);
      #1;
      if (o_valid !== 1'b1 || o_sof !== (i == 0) ||
          {o_dec_00, o_dec_01, o_dec_10, o_dec_11} !== expected_dec[i]) begin
        errors = errors + 1;
        $display("LOI ACSU buoc %0d: valid=%b sof=%b dec=%b mong doi=%b",
                 i + 1, o_valid, o_sof,
                 {o_dec_00, o_dec_01, o_dec_10, o_dec_11}, expected_dec[i]);
      end
      @(posedge clk);
      #1;
    end

    @(negedge clk);
    i_valid = 1'b0;
    i_sof = 1'b0;
    #1;
    if (o_slt_node !== 2'b01) begin
      errors = errors + 1;
      $display("LOI ACSU F3E2: slt_node=%b, mong doi 01", o_slt_node);
    end
    if (dut.pm00 !== 5'd4 || dut.pm01 !== 5'd2 ||
        dut.pm10 !== 5'd4 || dut.pm11 !== 5'd4) begin
      errors = errors + 1;
      $display("LOI ACSU F3E2: PM=%0d,%0d,%0d,%0d mong doi 4,2,4,4",
               dut.pm00, dut.pm01, dut.pm10, dut.pm11);
    end

    $display("tb_add_compare_select_unit F3E2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
