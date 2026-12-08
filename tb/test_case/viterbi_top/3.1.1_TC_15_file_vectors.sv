task automatic run_TC_15_file_vectors;
  integer errors, input_fd, output_fd, input_scan, output_scan, frame_count;
  reg [15:0] frame;
  reg [7:0] expected;
  string input_path, output_path;
  begin
    errors = 0;
    frame_count = 0;
    input_path = "../../data/input.txt";
    output_path = "../../data/output.txt";
    void'($value$plusargs("INPUT=%s", input_path));
    void'($value$plusargs("OUTPUT=%s", output_path));
    input_fd = $fopen(input_path, "r");
    output_fd = $fopen(output_path, "r");
    if (input_fd == 0 || output_fd == 0) begin
      if (input_fd != 0) $fclose(input_fd);
      if (output_fd != 0) $fclose(output_fd);
      $fatal(1, "Khong mo duoc file input/output: %s, %s", input_path, output_path);
    end

    tb.rstn = 1'b1;
    input_scan = $fscanf(input_fd, "%b", frame);
    output_scan = $fscanf(output_fd, "%b", expected);
    while (input_scan == 1 && output_scan == 1) begin
      send_top_frame(frame, expected, errors);
      frame_count = frame_count + 1;
      input_scan = $fscanf(input_fd, "%b", frame);
      output_scan = $fscanf(output_fd, "%b", expected);
    end
    if (input_scan != -1 || output_scan != -1 || frame_count == 0) begin
      errors = errors + 1;
      $display("LOI input/output khong cung so dong hoac khong co vector");
    end
    $fclose(input_fd);
    $fclose(output_fd);
    $display("Da kiem tra %0d frame tu file", frame_count);
    check_result("TC_15_file_vectors", errors);
  end
endtask
