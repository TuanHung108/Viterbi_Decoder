task automatic run_TC_27_output_data_on_done;
  integer errors, frame, waited, done_seen;
  reg [7:0] expected;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (frame = 0; frame < 32; frame = frame + 1) begin
      expected = frame * 7;
      @(negedge tb.clk);
      tb.input_data = encode_msg(expected);
      tb.viterbi_enable = 1'b1;
      @(posedge tb.clk);
      #1;
      tb.viterbi_enable = 1'b0;
      waited = 0;
      done_seen = 0;
      while (!done_seen && waited < 40) begin
        @(posedge tb.clk);
        #1;
        waited = waited + 1;
        if (tb.output_done === 1'b1) begin
          done_seen = 1;
          if (tb.output_data !== expected) begin
            errors = errors + 1;
            $display("LOI data tai done frame %0d: expected=%02h actual=%02h",
                     frame, expected, tb.output_data);
          end
        end
      end
      if (!done_seen) begin
        errors = errors + 1;
        $display("LOI timeout frame %0d", frame);
      end
      @(negedge tb.clk);
    end
    check_result("TC_27_output_data_on_done", errors);
  end
endtask
