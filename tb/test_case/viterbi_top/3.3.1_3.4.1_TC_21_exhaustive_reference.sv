task automatic run_TC_21_exhaustive_reference;
  integer errors, frame;
  reg [7:0] expected;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    for (frame = 0; frame < 65536; frame = frame + 1) begin
      expected = ref_decode(frame[15:0]);
      send_top_frame(frame[15:0], expected, errors);
      if (((frame + 1) % 8192) == 0)
        $display("TC_21: da kiem tra %0d / 65536 frame", frame + 1);
    end
    check_result("TC_21_exhaustive_reference", errors);
  end
endtask
