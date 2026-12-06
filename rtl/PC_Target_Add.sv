// Module: PC_Target_Add
// 功能：跳转地址加法器，Target_PC = Current_PC + Imm
// 端口规范：_i = input，_o = output
module PC_Target_Add (
    input  logic        clk_i,
    input  logic        rst_n_i,
    input  logic [31:0] Current_PC_i,
    input  logic [31:0] Imm_i,
    output logic [31:0] Target_PC_o
);

assign Target_PC_o = Current_PC_i + Imm_i;

endmodule
