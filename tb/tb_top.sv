module tb_top;
  viterbi_tb_if tb();
  string testcase;
  integer test_pass;

  viterbi_top dut_top (
    .clk(tb.clk),
    .rstn(tb.rstn),
    .input_data(tb.input_data),
    .viterbi_enable(tb.viterbi_enable),
    .output_data(tb.output_data),
    .output_done(tb.output_done)
  );

  branch_metric_unit dut_bmu (
    .i_pair(tb.bmu_i_pair),
    .o_bm00(tb.bmu_o_bm00),
    .o_bm01(tb.bmu_o_bm01),
    .o_bm10(tb.bmu_o_bm10),
    .o_bm11(tb.bmu_o_bm11)
  );

  extractor_unit dut_eu (
    .clk(tb.clk),
    .rstn(tb.eu_rstn),
    .viterbi_enable(tb.eu_enable),
    .input_data(tb.eu_input_data),
    .o_pair(tb.eu_o_pair),
    .o_valid(tb.eu_o_valid),
    .o_sof(tb.eu_o_sof)
  );

  add_compare_select_unit dut_acsu (
    .clk(tb.clk),
    .i_valid(tb.acsu_i_valid),
    .i_sof(tb.acsu_i_sof),
    .i_bm00(tb.acsu_i_bm00),
    .i_bm01(tb.acsu_i_bm01),
    .i_bm10(tb.acsu_i_bm10),
    .i_bm11(tb.acsu_i_bm11),
    .o_dec_00(tb.acsu_o_dec_00),
    .o_dec_01(tb.acsu_o_dec_01),
    .o_dec_10(tb.acsu_o_dec_10),
    .o_dec_11(tb.acsu_o_dec_11),
    .o_valid(tb.acsu_o_valid),
    .o_sof(tb.acsu_o_sof),
    .o_slt_node(tb.acsu_o_slt_node)
  );

  survivor_memory_unit dut_smu (
    .clk(tb.clk),
    .rstn(tb.smu_rstn),
    .i_valid(tb.smu_i_valid),
    .i_sof(tb.smu_i_sof),
    .i_dec_00(tb.smu_i_decisions[3]),
    .i_dec_01(tb.smu_i_decisions[2]),
    .i_dec_10(tb.smu_i_decisions[1]),
    .i_dec_11(tb.smu_i_decisions[0]),
    .o_bck_dec_00(tb.smu_o_back_decisions[3]),
    .o_bck_dec_01(tb.smu_o_back_decisions[2]),
    .o_bck_dec_10(tb.smu_o_back_decisions[1]),
    .o_bck_dec_11(tb.smu_o_back_decisions[0]),
    .o_memory_done(tb.smu_o_memory_done)
  );

  traceback_unit dut_tbu (
    .clk(tb.clk),
    .rstn(tb.tbu_rstn),
    .i_memory_done(tb.tbu_i_memory_done),
    .i_slt_node(tb.tbu_i_slt_node),
    .i_bck_dec_00(tb.tbu_i_back_decisions[3]),
    .i_bck_dec_01(tb.tbu_i_back_decisions[2]),
    .i_bck_dec_10(tb.tbu_i_back_decisions[1]),
    .i_bck_dec_11(tb.tbu_i_back_decisions[0]),
    .output_data(tb.tbu_o_data),
    .output_done(tb.tbu_o_done)
  );

  always #5 tb.clk = ~tb.clk;

  task automatic check_result(input string case_id, input integer errors);
    begin
      if (errors == 0) begin
        test_pass = 1;
        $display("%s: KET QUA: PASSED", case_id);
      end else begin
        $display("%s: KET QUA: FAILED (%0d loi)", case_id, errors);
        $fatal(1, "%s failed", case_id);
      end
    end
  endtask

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

  function automatic integer hamming(input integer a, input integer b);
    integer difference;
    begin
      difference = a ^ b;
      hamming = (difference & 1) + ((difference >> 1) & 1);
    end
  endfunction

  function automatic [7:0] ref_decode(input [15:0] frame_value);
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
        rx = (frame_value >> (14 - 2*step)) & 3;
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

  task automatic wait_top_output(
    input [7:0] expected,
    input integer max_wait,
    inout integer errors
  );
    integer waited;
    begin
      waited = 0;
      while (tb.output_done !== 1'b1 && waited < max_wait) begin
        @(negedge tb.clk);
        waited = waited + 1;
      end
      if (tb.output_done !== 1'b1) begin
        errors = errors + 1;
        $display("LOI output timeout, expected=%02h", expected);
      end else if (tb.output_data !== expected) begin
        errors = errors + 1;
        $display("LOI output expected=%02h actual=%02h", expected, tb.output_data);
      end
      if (tb.output_done === 1'b1) begin
        @(negedge tb.clk);
        if (tb.output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI output_done dai hon 1 chu ky");
        end
      end
    end
  endtask

  task automatic send_top_frame(
    input [15:0] frame,
    input [7:0] expected,
    inout integer errors
  );
    begin
      @(negedge tb.clk);
      tb.input_data = frame;
      tb.viterbi_enable = 1'b1;
      @(posedge tb.clk);
      #1;
      tb.input_data = ~frame;
      @(negedge tb.clk);
      tb.viterbi_enable = 1'b0;
      wait_top_output(expected, 40, errors);
    end
  endtask

  task automatic check_idle(input integer cycles, inout integer errors);
    integer cycle;
    begin
      for (cycle = 0; cycle < cycles; cycle = cycle + 1) begin
        @(posedge tb.clk);
        #1;
        if (tb.output_done !== 1'b0) begin
          errors = errors + 1;
          $display("LOI output_done bat ngo tai idle cycle %0d", cycle);
        end
      end
    end
  endtask

  `include "test_case/viterbi_top/1.2.1_TC_02_reset_idle.sv"
  `include "test_case/viterbi_top/1.2.2_TC_03_reset_each_cycle.sv"
  `include "test_case/viterbi_top/1.2.2_TC_04_reset_mid_cycle.sv"
  `include "test_case/viterbi_top/1.2.3_TC_05_enable_during_reset.sv"
  `include "test_case/viterbi_top/1.2.4_TC_06_random_init.sv"
  `include "test_case/viterbi_top/2.1.1_TC_07_sample_at_T0.sv"
  `include "test_case/viterbi_top/2.1.1_TC_08_data_change_after_accept.sv"
  `include "test_case/viterbi_top/2.1.2_TC_09_one_done_per_frame.sv"
  `include "test_case/viterbi_top/2.1.2_TC_10_enable_held_high.sv"
  `include "test_case/viterbi_top/2.2.1_TC_11_enable_while_busy.sv"
  `include "test_case/viterbi_top/2.2.1_TC_12_enable_at_T14.sv"
  `include "test_case/viterbi_top/2.3.1_TC_13_back_to_back_14.sv"
  `include "test_case/viterbi_top/2.3.2_TC_14_random_gap.sv"
  `include "test_case/viterbi_top/3.1.1_TC_15_file_vectors.sv"
  `include "test_case/viterbi_top/3.2.1_TC_16_spec_example.sv"
  `include "test_case/viterbi_top/3.2.2_TC_17_all_messages.sv"
  `include "test_case/viterbi_top/3.2.3_TC_18_special_patterns.sv"
  `include "test_case/viterbi_top/3.3.2_TC_20_multi_bit_error.sv"
  `include "test_case/viterbi_top/3.3.1_3.4.1_TC_21_exhaustive_reference.sv"
  `include "test_case/viterbi_top/3.4.2_TC_22_tie_break.sv"
  `include "test_case/viterbi_top/4.1.1_TC_24_latency_16.sv"
  `include "test_case/viterbi_top/4.1.2_TC_25_done_pulse_width.sv"
  `include "test_case/viterbi_top/4.1.3_TC_26_idle_no_done.sv"
  `include "test_case/viterbi_top/4.2.1_TC_27_output_data_on_done.sv"
  `include "test_case/viterbi_top/4.2.2_TC_28_bit_order.sv"

  `include "test_case/extractor_unit/5.1.1_TC_29_pair_order.sv"
  `include "test_case/extractor_unit/5.1.1_TC_30_drain.sv"
  `include "test_case/branch_metric_unit/5.2.1_TC_31_hamming_metrics.sv"
  `include "test_case/add_compare_select_unit/5.3.1_TC_32_path_metrics.sv"
  `include "test_case/add_compare_select_unit/5.3.1_TC_33_first_steps.sv"
  `include "test_case/survivor_memory_unit/5.4.1_TC_34_memory.sv"
  `include "test_case/traceback_unit/5.5.1_TC_35_traceback.sv"

  `include "test_case/branch_metric_unit/8.1.1_UT_01_all_pairs.sv"
  `include "test_case/branch_metric_unit/8.1.2_UT_02_f3e2_pairs.sv"
  `include "test_case/extractor_unit/8.2.1_UT_03_reset_enable.sv"
  `include "test_case/extractor_unit/8.2.2_UT_04_frame_pairs.sv"
  `include "test_case/extractor_unit/8.2.3_UT_05_busy_enable.sv"
  `include "test_case/extractor_unit/8.2.4_UT_06_idle_after_frame.sv"
  `include "test_case/add_compare_select_unit/8.3.1_UT_07_survivor_decisions.sv"
  `include "test_case/add_compare_select_unit/8.3.2_UT_08_final_node.sv"
  `include "test_case/survivor_memory_unit/8.4.1_UT_09_write_done.sv"
  `include "test_case/survivor_memory_unit/8.4.2_UT_10_reverse_read.sv"
  `include "test_case/traceback_unit/8.5.1_UT_11_reset.sv"
  `include "test_case/traceback_unit/8.5.2_UT_12_decode_done.sv"

  initial begin
    tb.clk = 1'b0;
    tb.rstn = 1'b0;
    tb.viterbi_enable = 1'b0;
    tb.input_data = 16'b0;
    tb.bmu_i_pair = 2'b0;
    tb.eu_rstn = 1'b0;
    tb.eu_enable = 1'b0;
    tb.eu_input_data = 16'b0;
    tb.acsu_i_valid = 1'b0;
    tb.acsu_i_sof = 1'b0;
    tb.acsu_i_bm00 = 2'b0;
    tb.acsu_i_bm01 = 2'b0;
    tb.acsu_i_bm10 = 2'b0;
    tb.acsu_i_bm11 = 2'b0;
    tb.smu_rstn = 1'b0;
    tb.smu_i_valid = 1'b0;
    tb.smu_i_sof = 1'b0;
    tb.smu_i_decisions = 4'b0;
    tb.tbu_rstn = 1'b0;
    tb.tbu_i_memory_done = 1'b0;
    tb.tbu_i_slt_node = 2'b0;
    tb.tbu_i_back_decisions = 4'b0;
    test_pass = 1'b0;

    if (!$value$plusargs("CASE=%s", testcase))
      $fatal(1, "Specify a Vplan testcase with +CASE=<case-id>");
    repeat (2) @(posedge tb.clk);
    #1;

    case (testcase)
      "TC_02_reset_idle": run_TC_02_reset_idle();
      "TC_03_reset_each_cycle": run_TC_03_reset_each_cycle();
      "TC_04_reset_mid_cycle": run_TC_04_reset_mid_cycle();
      "TC_05_enable_during_reset": run_TC_05_enable_during_reset();
      "TC_06_random_init": run_TC_06_random_init();
      "TC_07_sample_at_T0": run_TC_07_sample_at_T0();
      "TC_08_data_change_after_accept": run_TC_08_data_change_after_accept();
      "TC_09_one_done_per_frame": run_TC_09_one_done_per_frame();
      "TC_10_enable_held_high": run_TC_10_enable_held_high();
      "TC_11_enable_while_busy": run_TC_11_enable_while_busy();
      "TC_12_enable_at_T14": run_TC_12_enable_at_T14();
      "TC_13_back_to_back_14": run_TC_13_back_to_back_14();
      "TC_14_random_gap": run_TC_14_random_gap();
      "TC_15_file_vectors": run_TC_15_file_vectors();
      "TC_16_spec_example": run_TC_16_spec_example();
      "TC_17_all_messages": run_TC_17_all_messages();
      "TC_18_special_patterns": run_TC_18_special_patterns();
      "TC_20_multi_bit_error": run_TC_20_multi_bit_error();
      "TC_21_exhaustive_reference": run_TC_21_exhaustive_reference();
      "TC_22_tie_break": run_TC_22_tie_break();
      "TC_24_latency_16": run_TC_24_latency_16();
      "TC_25_done_pulse_width": run_TC_25_done_pulse_width();
      "TC_26_idle_no_done": run_TC_26_idle_no_done();
      "TC_27_output_data_on_done": run_TC_27_output_data_on_done();
      "TC_28_bit_order": run_TC_28_bit_order();
      "TC_29_pair_order": run_TC_29_pair_order();
      "TC_30_drain": run_TC_30_drain();
      "TC_31_hamming_metrics": run_TC_31_hamming_metrics();
      "TC_32_path_metrics": run_TC_32_path_metrics();
      "TC_33_first_steps": run_TC_33_first_steps();
      "TC_34_memory": run_TC_34_memory();
      "TC_35_traceback": run_TC_35_traceback();
      "UT_01_all_pairs": run_UT_01_all_pairs();
      "UT_02_f3e2_pairs": run_UT_02_f3e2_pairs();
      "UT_03_reset_enable": run_UT_03_reset_enable();
      "UT_04_frame_pairs": run_UT_04_frame_pairs();
      "UT_05_busy_enable": run_UT_05_busy_enable();
      "UT_06_idle_after_frame": run_UT_06_idle_after_frame();
      "UT_07_survivor_decisions": run_UT_07_survivor_decisions();
      "UT_08_final_node": run_UT_08_final_node();
      "UT_09_write_done": run_UT_09_write_done();
      "UT_10_reverse_read": run_UT_10_reverse_read();
      "UT_11_reset": run_UT_11_reset();
      "UT_12_decode_done": run_UT_12_decode_done();
      default: $fatal(1, "Unknown testcase %s", testcase);
    endcase

    $display("%s PASSED", testcase);
    $finish;
  end
endmodule
