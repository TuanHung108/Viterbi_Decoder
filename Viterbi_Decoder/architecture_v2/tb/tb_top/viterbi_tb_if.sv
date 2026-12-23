`timescale 1ns/1ps

interface viterbi_tb_if;

    // Tín hiệu do testbench điều khiển.
    logic        clk;
    logic        rstn;
    logic        viterbi_enable;
    logic [15:0] input_data;

    // Tín hiệu do bộ giải mã trả về.
    wire  [7:0]  output_data;
    wire         output_done;

endinterface
