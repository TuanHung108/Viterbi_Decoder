`timescale 1ns/1ps

module tb_viterbi_top_directed;

  localparam integer MAX_WAIT_CYCLES = 30;

  reg clk = 1'b0;
  reg rstn = 1'b0;
  reg viterbi_enable = 1'b0;
  reg [15:0] input_data = 16'd0;
  wire [7:0] output_data;
  wire output_done;

  integer errors = 0;
  integer wait_cycles;
  integer i;
  integer j;
  integer gap;
  reg [15:0] frame_value;
  reg [7:0] message_value;
  reg [15:0] tie_frames [0:7];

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
    integer s1, s0;
    begin
      s1 = (state >> 1) & 1;
      s0 = state & 1;
      branch_label = ((bit_in ^ s1 ^ s0) << 1) | (bit_in ^ s0);
    end
  endfunction

  function automatic integer hamming(input integer a, input integer b);
    integer d;
    begin
      d = a ^ b;
      hamming = (d & 1) + ((d >> 1) & 1);
    end
  endfunction

  function automatic [15:0] encode_msg(input [7:0] msg);
    integer state, bit_in, step;
    reg [15:0] encoded;
    begin
      state = 0;
      encoded = 16'd0;
      for (step = 0; step < 8; step = step + 1) begin
        bit_in = (msg >> (7-step)) & 1;
        encoded = (encoded << 2) | branch_label(state, bit_in);
        state = (bit_in << 1) | (state >> 1);
      end
      encode_msg = encoded;
    end
  endfunction

  function automatic [7:0] ref_decode(input [15:0] frame);
    integer pm [0:3];
    integer next_pm [0:3];
    integer predecessor [0:31];
    integer order [0:3];
    integer step, dst, rank, src0, src1, bit_in, rx, cost0, cost1, node;
    reg [7:0] decoded;
    begin
      pm[0] = 0;
      pm[1] = 23;
      pm[2] = 23;
      pm[3] = 23;

      for (step = 0; step < 8; step = step + 1) begin
        rx = (frame >> (14 - 2*step)) & 3;
        for (dst = 0; dst < 4; dst = dst + 1) begin
          bit_in = dst >> 1;
          src0 = (dst & 1) * 2;
          src1 = src0 + 1;
          cost0 = pm[src0] + hamming(rx, branch_label(src0, bit_in));
          cost1 = pm[src1] + hamming(rx, branch_label(src1, bit_in));
          if (cost0 <= cost1) begin
            next_pm[dst] = cost0;
            predecessor[step*4 + dst] = src0;
          end else begin
            next_pm[dst] = cost1;
            predecessor[step*4 + dst] = src1;
          end
        end
        for (dst = 0; dst < 4; dst = dst + 1)
          pm[dst] = next_pm[dst];
      end

      order[0] = 0;
      order[1] = 2;
      order[2] = 1;
      order[3] = 3;
      node = order[0];
      for (rank = 1; rank < 4; rank = rank + 1)
        if (pm[order[rank]] < pm[node]) node = order[rank];

      decoded = 8'd0;
      for (step = 7; step >= 0; step = step - 1) begin
        decoded[7-step] = node >> 1;
        node = predecessor[step*4 + node];
      end
      ref_decode = decoded;
    end
  endfunction

  task automatic check_frame(input [15:0] frame, input [7:0] expected);
    integer found;
    begin
      @(negedge clk);
      input_data = frame;
      viterbi_enable = 1'b1;
      @(posedge clk);
      #1;
      input_data = ~frame;
      @(negedge clk);
      viterbi_enable = 1'b0;

      wait_cycles = 0;
      found = 0;
      while (found == 0 && wait_cycles < MAX_WAIT_CYCLES) begin
        @(posedge clk);
        #1;
        input_data = $urandom;
        wait_cycles = wait_cycles + 1;
        if (output_done === 1'b1) found = 1;
      end

      if (found == 0) begin
        errors = errors + 1;
        $display("LOI frame=%04h: timeout output_done", frame);
      end else begin
        if (output_data !== expected) begin
          errors = errors + 1;
          $display("LOI frame=%04h: expected=%02h actual=%02h",
                   frame, expected, output_data);
        end
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI frame=%04h: output_done khong ha sau 1 chu ky", frame);
        end
      end
    end
  endtask

  task automatic check_latency;
    integer cycles;
    integer found;
    begin
      @(negedge clk);
      input_data = 16'hF3E2;
      viterbi_enable = 1'b1;
      @(posedge clk);
      #1;
      viterbi_enable = 1'b0;

      cycles = 0;
      found = 0;
      while (found == 0 && cycles < MAX_WAIT_CYCLES) begin
        @(posedge clk);
        #1;
        cycles = cycles + 1;
        if (output_done === 1'b1) found = 1;
      end

      if (found == 0) begin
        errors = errors + 1;
        $display("LOI latency: timeout output_done");
      end else begin
        if (cycles != 17) begin
          errors = errors + 1;
          $display("LOI latency: output_done sau %0d chu ky, Vplan yeu cau 17",
                   cycles);
        end
        if (output_data !== 8'hCA) begin
          errors = errors + 1;
          $display("LOI latency: output_data=%02h, mong doi CA", output_data);
        end
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI latency: output_done khong ha sau 1 chu ky");
        end
      end
    end
  endtask

  task automatic check_no_done(input integer cycles);
    integer n;
    begin
      for (n = 0; n < cycles; n = n + 1) begin
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI: output_done len khi khong co frame");
        end
      end
    end
  endtask

  task automatic reset_at_cycle(input integer cycle_num);
    integer n;
    begin
      rstn = 1'b0;
      viterbi_enable = 1'b0;
      repeat (2) @(posedge clk);
      @(negedge clk);
      rstn = 1'b1;
      @(negedge clk);
      input_data = 16'hF3E2;
      viterbi_enable = 1'b1;
      @(posedge clk);
      #1;
      viterbi_enable = 1'b0;
      for (n = 0; n < cycle_num; n = n + 1) begin
        @(posedge clk);
        #1;
      end
      rstn = 1'b0;
      #1;
      if (output_data !== 8'h00 || output_done !== 1'b0 || dut.eu.busy !== 1'b0) begin
        errors = errors + 1;
        $display("LOI reset T%0d: output hoac EU khong duoc reset", cycle_num);
      end
      repeat (2) @(posedge clk);
      @(negedge clk);
      rstn = 1'b1;
      check_no_done(30);
      check_frame(16'hF3E2, 8'hCA);
    end
  endtask

  task automatic test_random_init;
    integer n;
    begin
      for (n = 0; n < 100; n = n + 1) begin
        @(negedge clk);
        rstn = 1'b1;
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
        rstn = 1'b0;
        #1;
        if (dut.eu.busy !== 1'b0 || dut.eu.count !== 4'd0 ||
            dut.smu.k !== 3'd0 || dut.smu.read_mode !== 1'b0 ||
            dut.tbu.run !== 1'b0 || output_data !== 8'd0 ||
            output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI random_init lan %0d: reset khong xoa trang thai", n);
        end
        @(negedge clk);
        rstn = 1'b1;
        check_frame(encode_msg(n[7:0]), n[7:0]);
      end
    end
  endtask

  task automatic test_sample_at_t0;
    begin
      check_frame(encode_msg(8'hA6), 8'hA6);
    end
  endtask

  task automatic test_busy_enable;
    integer found;
    begin
      @(negedge clk);
      input_data = 16'hF3E2;
      viterbi_enable = 1'b1;
      @(posedge clk);
      #1;
      repeat (13) @(posedge clk);
      @(negedge clk);
      input_data = encode_msg(8'h35);
      @(posedge clk);
      #1;
      @(negedge clk);
      viterbi_enable = 1'b0;

      found = 0;
      wait_cycles = 0;
      while (found == 0 && wait_cycles < MAX_WAIT_CYCLES) begin
        @(posedge clk);
        #1;
        wait_cycles = wait_cycles + 1;
        if (output_done === 1'b1) found = 1;
      end
      if (found == 0 || output_data !== 8'hCA) begin
        errors = errors + 1;
        $display("LOI busy_enable: frame 1 khong tra CA");
      end else begin
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI busy_enable: done frame 1 khong phai 1 chu ky");
        end
      end

      found = 0;
      wait_cycles = 0;
      while (found == 0 && wait_cycles < MAX_WAIT_CYCLES) begin
        @(posedge clk);
        #1;
        wait_cycles = wait_cycles + 1;
        if (output_done === 1'b1) found = 1;
      end
      if (found == 0 || output_data !== 8'h35) begin
        errors = errors + 1;
        $display("LOI busy_enable: frame 2 khong duoc chap nhan tai T14");
      end
      if (found != 0) begin
        @(posedge clk);
        #1;
        if (output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI busy_enable: done frame 2 khong phai 1 chu ky");
        end
      end
      check_no_done(30);
    end
  endtask

  task automatic test_back_to_back;
    integer sent;
    integer received;
    integer timeout;
    begin
      received = 0;
      fork
        begin : driver
          @(negedge clk);
          viterbi_enable = 1'b1;
          input_data = encode_msg(8'd0);
          for (sent = 0; sent < 1000; sent = sent + 1) begin
            @(posedge clk);
            #1;
            if (sent < 999) begin
              repeat (13) @(posedge clk);
              @(negedge clk);
              input_data = encode_msg((sent + 1) & 8'hFF);
            end else begin
              @(negedge clk);
              viterbi_enable = 1'b0;
            end
          end
        end
        begin : monitor
          for (received = 0; received < 1000; received = received + 1) begin
            timeout = 0;
            while (output_done !== 1'b1 && timeout < 30) begin
              @(posedge clk);
              #1;
              timeout = timeout + 1;
            end
            if (output_done !== 1'b1) begin
              errors = errors + 1;
              $display("LOI back_to_back frame %0d: timeout", received);
            end else if (output_data !== received[7:0]) begin
              errors = errors + 1;
              if (errors <= 20)
                $display("LOI back_to_back frame %0d: actual=%02h",
                         received, output_data);
            end
            @(posedge clk);
            #1;
            if (output_done !== 1'b0) begin
              errors = errors + 1;
              $display("LOI back_to_back: done khong phai xung");
            end
          end
        end
      join
    end
  endtask

  task automatic test_random_gap;
    integer n;
    begin
      for (n = 0; n < 1000; n = n + 1) begin
        check_frame(encode_msg(n[7:0]), n[7:0]);
        gap = $urandom_range(14, 40);
        check_no_done(gap);
      end
    end
  endtask

  initial begin
    tie_frames[0] = 16'h0007;
    tie_frames[1] = 16'h0000;
    tie_frames[2] = 16'h0004;
    tie_frames[3] = 16'h0000;
    tie_frames[4] = 16'h0001;
    tie_frames[5] = 16'h000C;
    tie_frames[6] = 16'h0003;
    tie_frames[7] = 16'h0005;

    repeat (3) @(posedge clk);
    #1;
    if (output_data !== 8'h00 || output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI reset_idle: output khong ve 0");
    end
    @(negedge clk);
    rstn = 1'b1;
    check_no_done(30);

    check_frame(16'hF3E2, 8'hCA);
    check_latency();
    test_sample_at_t0();

    for (i = 1; i <= 17; i = i + 1)
      reset_at_cycle(i);

    @(negedge clk);
    input_data = 16'hF3E2;
    viterbi_enable = 1'b1;
    @(posedge clk);
    #1;
    viterbi_enable = 1'b0;
    @(negedge clk);
    #2;
    rstn = 1'b0;
    #1;
    if (dut.eu.busy !== 1'b0 || output_done !== 1'b0) begin
      errors = errors + 1;
      $display("LOI reset_midcycle: reset bat dong bo khong xoa EU");
    end
    repeat (2) @(posedge clk);
    @(negedge clk);
    rstn = 1'b1;
    check_no_done(30);
    check_frame(16'hF3E2, 8'hCA);

    @(negedge clk);
    rstn = 1'b0;
    viterbi_enable = 1'b1;
    input_data = 16'hF3E2;
    repeat (3) @(posedge clk);
    #1;
    if (output_done !== 1'b0 || dut.eu.busy !== 1'b0) begin
      errors = errors + 1;
      $display("LOI enable_during_reset");
    end
    @(negedge clk);
    viterbi_enable = 1'b0;
    rstn = 1'b1;
    check_frame(16'hF3E2, 8'hCA);

    test_random_init();
    check_frame(encode_msg(8'hA6), 8'hA6);

    test_busy_enable();

    for (i = 0; i < 256; i = i + 1) begin
      message_value = i[7:0];
      frame_value = encode_msg(message_value);
      if (ref_decode(frame_value) !== message_value) begin
        errors = errors + 1;
        $display("LOI ref_model_selfcheck message=%02h", message_value);
      end
      check_frame(frame_value, message_value);
    end

    check_frame(encode_msg(8'h00), 8'h00);
    check_frame(encode_msg(8'hFF), 8'hFF);
    check_frame(encode_msg(8'hAA), 8'hAA);
    check_frame(encode_msg(8'h55), 8'h55);
    check_frame(encode_msg(8'h80), 8'h80);
    check_frame(encode_msg(8'h01), 8'h01);
    check_frame(encode_msg(8'hCA), 8'hCA);
    check_frame(encode_msg(8'h35), 8'h35);

    for (i = 0; i < 16; i = i + 1) begin
      frame_value = encode_msg(8'hCA) ^ (16'h8000 >> i);
      check_frame(frame_value, ref_decode(frame_value));
    end

    check_frame(encode_msg(8'hA5) ^ 16'hA55A,
                ref_decode(encode_msg(8'hA5) ^ 16'hA55A));
    check_frame(encode_msg(8'h3C) ^ 16'hF00F,
                ref_decode(encode_msg(8'h3C) ^ 16'hF00F));

    for (i = 0; i < 8; i = i + 1)
      check_frame(tie_frames[i], ref_decode(tie_frames[i]));

    check_no_done(1000);
    test_back_to_back();
    test_random_gap();

    $display("tb_viterbi_top_directed: errors=%0d", errors);
    if (errors == 0) $display("KET QUA: PASSED");
    else             $display("KET QUA: FAILED");
    $finish;
  end

endmodule
