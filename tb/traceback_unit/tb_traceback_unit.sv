`timescale 1ns/1ps

module tb_traceback_unit;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg i_memory_done = 1'b0;
  reg [1:0] i_slt_node = 2'b01;
  reg [3:0] back_dec = 4'b0000;
  wire [7:0] output_data;
  wire output_done;

  reg [3:0] reverse_dec [0:7];
  integer errors = 0;
  integer i;

  traceback_unit dut (
    .clk(clk),
    .rstn(rstn),
    .i_memory_done(i_memory_done),
    .i_slt_node(i_slt_node),
    .i_bck_dec_00(back_dec[3]),
    .i_bck_dec_01(back_dec[2]),
    .i_bck_dec_10(back_dec[1]),
    .i_bck_dec_11(back_dec[0]),
    .output_data(output_data),
    .output_done(output_done)
  );

  always #5 clk = ~clk;

  initial begin
    reverse_dec[0] = 4'b0000;
    reverse_dec[1] = 4'b0000;
    reverse_dec[2] = 4'b1111;
    reverse_dec[3] = 4'b1000;
    reverse_dec[4] = 4'b1101;
    reverse_dec[5] = 4'b0001;
    reverse_dec[6] = 4'b0010;
    reverse_dec[7] = 4'b0000;

    repeat (2) @(posedge clk);
    #1;
    if (output_data !== 8'h00 || output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI TBU: output khong ve 0 trong reset");
    end

    @(negedge clk);
    rstn = 1'b1;
    i_memory_done = 1'b1;
    back_dec = reverse_dec[7];
    @(posedge clk);
    #1;
    if (output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI TBU: output_done len som");
    end

    for (i = 6; i >= 0; i = i - 1) begin
      @(negedge clk);
      i_memory_done = 1'b0;
      back_dec = reverse_dec[i];
      @(posedge clk);
      #1;
      if (i == 0) begin
        if (output_done !== 1'b0 || output_data !== 8'hCA) begin
          errors = errors + 1;
          $display("LOI TBU F3E2: done=%b data=%02h, mong doi done=0 data=CA",
                   output_done, output_data);
        end
      end else if (output_done !== 1'b0) begin
        errors = errors + 1;
        $display("LOI TBU: output_done len som");
      end
    end

    @(posedge clk);
    #1;
    if (output_done !== 1'b1 || output_data !== 8'hCA) begin
      errors = errors + 1;
      $display("LOI TBU F3E2: done=%b data=%02h, mong doi done=1 data=CA",
               output_done, output_data);
    end

    @(posedge clk);
    #1;
    if (output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI TBU: output_done khong ha sau mot chu ky");
    end

    $display("tb_traceback_unit F3E2: %0d loi", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
