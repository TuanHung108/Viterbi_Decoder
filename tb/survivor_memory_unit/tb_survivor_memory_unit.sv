`timescale 1ns/1ps

module tb_survivor_memory_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_valid = 1'b0;
  reg i_sof = 1'b0;
  reg [3:0] decisions = 4'b0000;
  wire bck_dec_00, bck_dec_01, bck_dec_10, bck_dec_11;
  wire o_memory_done;

  reg [3:0] expected_dec [0:7];
  integer errors = 0;
  integer i;
  reg [3:0] expected_back;

  survivor_memory_unit dut (
    .clk(clk),
    .rstn(rstn),
    .i_valid(i_valid),
    .i_sof(i_sof),
    .i_dec_00(decisions[3]),
    .i_dec_01(decisions[2]),
    .i_dec_10(decisions[1]),
    .i_dec_11(decisions[0]),
    .o_bck_dec_00(bck_dec_00),
    .o_bck_dec_01(bck_dec_01),
    .o_bck_dec_10(bck_dec_10),
    .o_bck_dec_11(bck_dec_11),
    .o_memory_done(o_memory_done)
  );

  always #5 clk = ~clk;

  task automatic check_back(input [3:0] expected, input integer step);
    begin
      if ({bck_dec_00, bck_dec_01, bck_dec_10, bck_dec_11} !== expected) begin
        errors = errors + 1;
        $display("LOI SMU doc buoc %0d: back=%b, mong doi=%b",
                 step, {bck_dec_00, bck_dec_01, bck_dec_10, bck_dec_11}, expected);
      end
    end
  endtask

  initial begin
    expected_dec[0] = 4'b0000;
    expected_dec[1] = 4'b0000;
    expected_dec[2] = 4'b1111;
    expected_dec[3] = 4'b1000;
    expected_dec[4] = 4'b1101;
    expected_dec[5] = 4'b0001;
    expected_dec[6] = 4'b0010;
    expected_dec[7] = 4'b0000;

    // Kiểm tra đầu vào valid vẫn bị bỏ qua khi reset đang giữ mức thấp.
    i_valid = 1'b1;
    i_sof = 1'b1;
    decisions = 4'b1111;
    repeat (2) @(posedge clk);
    #1;
    if (dut.k !== 3'd0 || dut.read_mode !== 1'b0 ||
        {bck_dec_00, bck_dec_01, bck_dec_10, bck_dec_11} !== 4'b0000 ||
        o_memory_done !== 1'b0) begin
      errors = errors + 1;
      $display("Reset khong uu tien hon i_valid");
    end
    @(negedge clk);
    rstn = 1'b1;
    i_valid = 1'b0;
    i_sof = 1'b0;

    for (i = 0; i < 8; i = i + 1) begin
      @(negedge clk);
      i_valid = 1'b1;
      i_sof = (i == 0);
      decisions = expected_dec[i];
      @(posedge clk);
      #1;
      if (i == 7) begin
        if (o_memory_done !== 1'b1) begin
          errors = errors + 1;
          $display("LOI SMU F3E2: memory_done khong len sau buoc ghi 8");
        end
        check_back(expected_dec[7], 8);
      end else if (o_memory_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI SMU F3E2: memory_done len som tai buoc %0d", i + 1);
      end
    end

    i_valid = 1'b0;
    i_sof = 1'b0;
    for (i = 1; i <= 5; i = i + 1) begin
      @(posedge clk);
      #1;
      if (o_memory_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI SMU: memory_done khong phai xung 1 chu ky");
      end
      check_back(expected_dec[7-i], 8-i);
    end

    @(posedge clk);
    #1;
    check_back(4'b0000, 0);

    @(negedge clk);
    dut.read_mode = 1'b1;
    dut.k = 3'd6;
    #1;
    check_back(4'b0000, 6);

    $display("tb_survivor_memory_unit F3E2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
