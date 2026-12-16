task automatic run_TC_26_idle_no_done;
  integer errors;
  begin
    errors = 0;
    tb.rstn = 1'b1;
    check_idle(1000, errors);
    check_result("TC_26_idle_no_done", errors);
  end
endtask
