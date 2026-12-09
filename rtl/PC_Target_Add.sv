// 模块名称: PC_Target_Add
// 功能: 计算分支、跳转指令的目标PC地址
//       运算公式：目标PC = 当前PC值 + 偏移立即数
// 端口规范: 后缀 _i = 输入端口，后缀 _o = 输出端口
// 说明: 纯组合逻辑模块，不需要时钟、复位信号

`timescale 1ns/1ps

module PC_Target_Add (
    input  logic [31:0] Current_PC_i, // 当前程序计数器PC的值
    input  logic [31:0] Imm_i,        // 分支/跳转使用的偏移立即数
    output logic [31:0] Target_PC_o   // 计算得到的跳转目标PC地址
);

assign Target_PC_o = Current_PC_i + Imm_i;

endmodule
