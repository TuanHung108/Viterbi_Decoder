`timescale 1ns/1ps

module tb_viterbi_top_f3e2;

  localparam integer MAX_WAIT_CYCLES = 30;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'hF3E2;
  wire [7:0] output_data;
  wire output_done;

  integer errors = 0;
  integer wait_cycles;

  viterbi_top dut (
    .clk(clk),
    .rstn(rstn),
    .input_data(input_data),
    .viterbi_enable(viterbi_enable),
    .output_data(output_data),
    .output_done(output_done)
  );

  always #5 clk = ~clk;

  initial begin
    repeat (3) @(posedge clk);
    @(negedge clk);
    rstn = 1'b1;

    @(negedge clk);
    viterbi_enable = 1'b1;
    @(negedge clk);
    viterbi_enable = 1'b0;

    wait_cycles = 0;
    while (output_done !== 1'b1 && wait_cycles < MAX_WAIT_CYCLES) begin
      @(negedge clk);
      wait_cycles = wait_cycles + 1;
    end

    if (output_done !== 1'b1) begin
      errors = errors + 1;
      $display("LOI top F3E2: timeout, khong nhan duoc output_done");
    end else if (output_data !== 8'hCA) begin
      errors = errors + 1;
      $display("LOI top F3E2: expected=CA, actual=%02h", output_data);
    end

    if (output_done === 1'b1) begin
      @(negedge clk);
      if (output_done === 1'b1) begin
        errors = errors + 1;
        $display("LOI top F3E2: output_done dai hon 1 chu ky");
      end
    end

    $display("tb_viterbi_top_f3e2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
