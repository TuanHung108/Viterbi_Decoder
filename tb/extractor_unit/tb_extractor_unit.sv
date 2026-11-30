`timescale 1ns/1ps

module tb_extractor_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'hF3E2;
  wire [1:0] o_pair;
  wire o_valid, o_sof;

  reg [1:0] expected_pair [0:7];
  integer errors = 0;
  integer i;

  extractor_unit dut (
    .clk(clk),
    .rstn(rstn),
    .viterbi_enable(viterbi_enable),
    .input_data(input_data),
    .o_pair(o_pair),
    .o_valid(o_valid),
    .o_sof(o_sof)
  );

  always #5 clk = ~clk;

  initial begin
    expected_pair[0] = 2'b11;
    expected_pair[1] = 2'b11;
    expected_pair[2] = 2'b00;
    expected_pair[3] = 2'b11;
    expected_pair[4] = 2'b11;
    expected_pair[5] = 2'b10;
    expected_pair[6] = 2'b00;
    expected_pair[7] = 2'b10;

    viterbi_enable = 1'b1;
    repeat (2) @(posedge clk);
    #1;
    if (o_valid !== 1'b0 || o_sof !== 1'b0 || o_pair !== 2'b00) begin
      errors = errors + 1;
      $display("LOI extractor: dau ra khong idle trong reset");
    end

    @(negedge clk);
    rstn = 1'b1;
    viterbi_enable = 1'b0;
    @(negedge clk);
    viterbi_enable = 1'b1;
    @(negedge clk);
    viterbi_enable = 1'b0;

    for (i = 0; i < 8; i = i + 1) begin
      if (o_valid !== 1'b1 || o_sof !== (i == 0) || o_pair !== expected_pair[i]) begin
        errors = errors + 1;
        $display("LOI extractor chu ky %0d: valid=%b sof=%b pair=%b mong doi pair=%b",
                 i + 1, o_valid, o_sof, o_pair, expected_pair[i]);
      end
      if (i == 2) begin
        viterbi_enable = 1'b1;
        input_data = 16'hFFFF;
      end
      @(negedge clk);
      viterbi_enable = 1'b0;
    end

    if (o_valid !== 1'b0 || o_sof !== 1'b0 || o_pair !== 2'b00) begin
      errors = errors + 1;
      $display("LOI extractor: valid/sof/pair khong ve 0 sau 8 cap bit");
    end

    for (i = 0; i < 5; i = i + 1) begin
      @(posedge clk);
      #1;
      if (o_valid !== 1'b0 || o_sof !== 1'b0 || o_pair !== 2'b00) begin
        errors = errors + 1;
        $display("LOI extractor drain chu ky %0d", i + 1);
      end
    end
    if (dut.busy !== 1'b0) begin
      errors = errors + 1;
      $display("LOI extractor: busy khong ve 0 sau drain");
    end

    @(negedge clk);
    dut.busy = 1'b1;
    dut.count = 4'd13;
    @(posedge clk);
    #1;
    if (dut.busy !== 1'b1 || o_valid !== 1'b0 || o_pair !== 2'b00) begin
      errors = errors + 1;
      $display("LOI extractor: count ngoai pham vi khong giu duoc trang thai an toan");
    end

    @(negedge clk);
    dut.busy = 1'b0;
    dut.count = 4'bxxxx;
    #1;
    if (dut.pair_sel !== 2'b00 || o_valid !== 1'b0 || o_pair !== 2'b00) begin
      errors = errors + 1;
      $display("LOI extractor: count X khong ve gia tri an toan");
    end

    $display("tb_extractor_unit F3E2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
