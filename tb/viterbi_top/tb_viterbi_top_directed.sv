`timescale 1ns/1ps

module tb_viterbi_top_directed;

  reg clk = 0;
  reg rstn = 0;
  reg viterbi_enable = 0;
  reg [15:0] input_data = 0;
  wire [7:0] output_data;
  wire output_done;

  integer errors = 0;
  integer i, j;
  integer cycles;

  viterbi_top dut (
    .clk(clk),
    .rstn(rstn),
    .input_data(input_data),
    .viterbi_enable(viterbi_enable),
    .output_data(output_data),
    .output_done(output_done)
  );

  always #5 clk = ~clk;

  function automatic integer branch_label(input integer state, input integer bit_in);
    begin
      branch_label = ((bit_in ^ ((state >> 1) & 1) ^ (state & 1)) << 1) |
                     (bit_in ^ (state & 1));
    end
  endfunction

  function automatic [15:0] encode_msg(input [7:0] msg);
    integer state, bit_in, step;
    reg [15:0] encoded;
    begin
      state = 0;
      encoded = 0;
      for (step = 0; step < 8; step = step + 1) begin
        bit_in = (msg >> (7-step)) & 1;
        encoded = (encoded << 2) | branch_label(state, bit_in);
        state = (bit_in << 1) | (state >> 1);
      end
      encode_msg = encoded;
    end
  endfunction

  task automatic wait_output(input [7:0] expected);
    integer n;
    begin
      n = 0;
      while (output_done !== 1'b1 && n < 24) begin
        @(posedge clk);
        #1;
        input_data = $urandom;
        n = n + 1;
      end

      if (output_done !== 1'b1) begin
        errors = errors + 1;
        $display("LOI: timeout output_done");
      end
      else if (output_data !== expected) begin
        errors = errors + 1;
        $display("LOI: expected=%02h actual=%02h", expected, output_data);
      end

      if (output_done === 1'b1) begin
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI: output_done khong phai xung 1 chu ky");
        end
      end
    end
  endtask

  task automatic send_frame(input [15:0] frame, input [7:0] expected);
    begin
      @(negedge clk);
      input_data = frame;
      viterbi_enable = 1;
      @(posedge clk);
      #1;
      input_data = ~frame;
      @(negedge clk);
      viterbi_enable = 0;
      wait_output(expected);
    end
  endtask

  task automatic check_idle(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI: output_done len khi khong co frame");
        end
      end
    end
  endtask

  task automatic check_latency;
    begin
      @(negedge clk);
      input_data = 16'hF3E2;
      viterbi_enable = 1;
      @(posedge clk);
      #1;
      viterbi_enable = 0;

      for (cycles = 1; cycles <= 16; cycles = cycles + 1) begin
        @(posedge clk);
        #1;
        if (cycles < 16 && output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI: output_done len som tai T%0d", cycles);
        end
      end
      if (output_done !== 1'b1 || output_data !== 8'hCA) begin
        errors = errors + 1;
        $display("LOI: T16 done=%b data=%02h, mong doi 1/CA",
                 output_done, output_data);
      end
      @(posedge clk);
      #1;
      if (output_done !== 1'b0) errors = errors + 1;
    end
  endtask

  task automatic reset_during_frame(input integer cycle_no);
    integer k;
    begin
      rstn = 0;
      viterbi_enable = 0;
      repeat (2) @(posedge clk);
      @(negedge clk);
      rstn = 1;
      input_data = 16'hF3E2;
      viterbi_enable = 1;
      @(posedge clk);
      #1;
      viterbi_enable = 0;
      for (k = 0; k < cycle_no; k = k + 1) begin
        @(posedge clk);
        #1;
      end
      rstn = 0;
      #1;
      if (output_data !== 0 || output_done !== 0 || dut.eu.busy !== 0) begin
        errors = errors + 1;
        $display("LOI: reset tai T%0d khong huy frame", cycle_no);
      end
      repeat (2) @(posedge clk);
      @(negedge clk);
      rstn = 1;
      check_idle(20);
      send_frame(16'hF3E2, 8'hCA);
    end
  endtask

  task automatic random_state_reset;
    begin
      @(negedge clk);
      rstn = 1;
      dut.eu.frame = $urandom;
      dut.eu.count = $urandom;
      dut.eu.busy = $urandom;
      dut.acsu.pm00 = $urandom;
      dut.acsu.pm01 = $urandom;
      dut.acsu.pm10 = $urandom;
      dut.acsu.pm11 = $urandom;
      dut.acsu.i_sof_d = $urandom;
      for (j = 0; j < 6; j = j + 1)
        dut.smu.mem[j] = $urandom;
      dut.smu.k = $urandom;
      dut.smu.read_mode = $urandom;
      dut.tbu.sh = $urandom;
      dut.tbu.cur = $urandom;
      dut.tbu.run = $urandom;
      rstn = 0;
      #1;
      if (dut.eu.count !== 0 || dut.eu.busy !== 0 ||
          dut.smu.k !== 0 || dut.smu.read_mode !== 0 ||
          dut.tbu.run !== 0 || output_data !== 0 || output_done !== 0) begin
        errors = errors + 1;
        $display("LOI: reset khong xoa trang thai ban dau");
      end
      @(negedge clk);
      rstn = 1;
      send_frame(encode_msg(8'hA6), 8'hA6);
    end
  endtask

  task automatic enable_while_busy;
    begin
      @(negedge clk);
      input_data = 16'hF3E2;
      viterbi_enable = 1;
      @(posedge clk);
      #1;
      repeat (13) @(posedge clk);
      @(negedge clk);
      input_data = encode_msg(8'h35);
      @(posedge clk);
      #1;
      @(negedge clk);
      viterbi_enable = 0;
      wait_output(8'hCA);
      wait_output(8'h35);
      check_idle(20);
    end
  endtask

  task automatic back_to_back;
    integer sent, received, waited;
    begin
      fork
        begin
          @(negedge clk);
          for (sent = 0; sent < 8; sent = sent + 1) begin
            input_data = encode_msg(sent);
            viterbi_enable = 1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 0;
            if (sent < 7) begin
              repeat (13) @(posedge clk);
              @(negedge clk);
            end
          end
        end
        begin
          for (received = 0; received < 8; received = received + 1) begin
            waited = 0;
            while (output_done !== 1'b1 && waited < 24) begin
              @(posedge clk);
              #1;
              waited = waited + 1;
            end
            if (output_done !== 1'b1 || output_data !== received[7:0]) begin
              errors = errors + 1;
              $display("LOI back-to-back frame %0d, data=%02h",
                       received, output_data);
            end
            @(posedge clk);
            #1;
            if (output_done !== 1'b0) errors = errors + 1;
          end
        end
      join
    end
  endtask

  initial begin
    repeat (3) @(posedge clk);
    #1;
    if (output_data !== 0 || output_done !== 0) errors = errors + 1;
    @(negedge clk);
    rstn = 1;
    check_idle(1000);

    send_frame(16'hF3E2, 8'hCA);
    check_latency();

    for (i = 1; i <= 17; i = i + 1)
      reset_during_frame(i);

    // Reset giua chu ky de kiem tra tinh bat dong bo.
    @(negedge clk);
    viterbi_enable = 1;
    input_data = 16'hF3E2;
    @(posedge clk);
    #1;
    @(negedge clk);
    #2;
    rstn = 0;
    #1;
    if (dut.eu.busy !== 0 || output_done !== 0) errors = errors + 1;
    repeat (2) @(posedge clk);
    @(negedge clk);
    rstn = 1;
    viterbi_enable = 0;
    check_idle(20);
    send_frame(16'hF3E2, 8'hCA);

    // Enable trong reset bi bo qua.
    @(negedge clk);
    rstn = 0;
    viterbi_enable = 1;
    input_data = 16'hF3E2;
    repeat (3) @(posedge clk);
    #1;
    if (dut.eu.busy !== 0 || output_done !== 0) errors = errors + 1;
    @(negedge clk);
    rstn = 1;
    viterbi_enable = 0;
    send_frame(16'hF3E2, 8'hCA);

    random_state_reset();
    enable_while_busy();

    // Tat ca 256 ban tin khong loi, ke ca cac mau dac biet.
    for (i = 0; i < 256; i = i + 1)
      send_frame(encode_msg(i), i[7:0]);

    // Loi mot bit va mot so mau loi nhieu bit.
    for (i = 0; i < 16; i = i + 1)
      send_frame(16'hD7E2 ^ (16'h8000 >> i), 8'hCA);
    send_frame(16'h47A2, 8'hCA);
    send_frame(16'hFDA8, 8'h95);

    // Cac vector nay tao truong hop hoa khi chon nhanh.
    send_frame(16'h0007, 8'h01);
    send_frame(16'h0000, 8'h00);
    send_frame(16'h0004, 8'h00);
    send_frame(16'h0001, 8'h00);
    send_frame(16'h000C, 8'h02);
    send_frame(16'h0003, 8'h01);
    send_frame(16'h0005, 8'h03);

    back_to_back();
    for (i = 0; i < 8; i = i + 1) begin
      send_frame(encode_msg(i * 29), (i * 29) & 8'hFF);
      check_idle($urandom_range(14, 30));
    end

    $display("tb_viterbi_top_directed: errors=%0d", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
