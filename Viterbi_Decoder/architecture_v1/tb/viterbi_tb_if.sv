interface viterbi_tb_if;
  logic clk;

  logic rstn;
  logic viterbi_enable;
  logic [15:0] input_data;
  wire [7:0] output_data;
  wire output_done;

  logic [1:0] bmu_i_pair;
  wire [1:0] bmu_o_bm00, bmu_o_bm01, bmu_o_bm10, bmu_o_bm11;

  logic eu_rstn;
  logic eu_enable;
  logic [15:0] eu_input_data;
  wire [1:0] eu_o_pair;
  wire eu_o_valid, eu_o_sof;

  logic acsu_i_valid, acsu_i_sof;
  logic [1:0] acsu_i_bm00, acsu_i_bm01, acsu_i_bm10, acsu_i_bm11;
  wire acsu_o_dec_00, acsu_o_dec_01, acsu_o_dec_10, acsu_o_dec_11;
  wire acsu_o_valid, acsu_o_sof;
  wire [1:0] acsu_o_slt_node;

  logic smu_rstn, smu_i_valid, smu_i_sof;
  logic [3:0] smu_i_decisions;
  wire [3:0] smu_o_back_decisions;
  wire smu_o_memory_done;

  logic tbu_rstn, tbu_i_memory_done;
  logic [1:0] tbu_i_slt_node;
  logic [3:0] tbu_i_back_decisions;
  wire [7:0] tbu_o_data;
  wire tbu_o_done;
endinterface
