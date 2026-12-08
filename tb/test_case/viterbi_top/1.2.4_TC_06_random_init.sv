task automatic run_TC_06_random_init;
  integer errors, iteration, index;
  begin
    errors = 0;
    for (iteration = 0; iteration < 100; iteration = iteration + 1) begin
      @(negedge tb.clk);
      tb.rstn = 1'b1;
      #1;
      dut_top.eu.frame = $urandom;
      dut_top.eu.count = $urandom;
      dut_top.eu.busy = $urandom;
      dut_top.acsu.pm00 = $urandom;
      dut_top.acsu.pm01 = $urandom;
      dut_top.acsu.pm10 = $urandom;
      dut_top.acsu.pm11 = $urandom;
      dut_top.acsu.i_sof_d = $urandom;
      for (index = 0; index < 6; index = index + 1)
        dut_top.smu.mem[index] = $urandom;
      dut_top.smu.k = $urandom;
      dut_top.smu.read_mode = $urandom;
      dut_top.tbu.sh = $urandom;
      dut_top.tbu.cur = $urandom;
      dut_top.tbu.run = $urandom;
      #1;
      tb.rstn = 1'b0;
      #1;
      if (dut_top.eu.count !== 0 || dut_top.eu.busy !== 0 ||
          dut_top.smu.k !== 0 || dut_top.smu.read_mode !== 0 ||
          dut_top.tbu.run !== 0 || tb.output_data !== 0 ||
          tb.output_done !== 0) begin
        errors = errors + 1;
        $display("LOI reset sau random initialization lan %0d", iteration);
      end
      repeat (2) @(posedge tb.clk);
      @(negedge tb.clk);
      tb.rstn = 1'b1;
      send_top_frame(encode_msg(8'hA6), 8'hA6, errors);
    end
    check_result("TC_06_random_init", errors);
  end
endtask
