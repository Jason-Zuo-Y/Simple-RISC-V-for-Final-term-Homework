`timescale 1ns / 1ps

// =====================================================================
// 模块名称：Op_CMP
// 语言：SystemVerilog
// 功能：比较两个 32 位源寄存器数据，供 beq/bne 条件分支判断使用
// 端口规范：输入端口后缀 _i，输出端口后缀 _o
// 说明：纯组合逻辑，无时钟、无复位；使能信号高有效
// =====================================================================
module Op_CMP (
    input  logic [31:0] rs1_data_i,  // 源操作数 1
    input  logic [31:0] rs2_data_i,  // 源操作数 2
    input  logic        en_CMP_i,    // 比较器使能，1 工作，0 关闭
    output logic        Zero_o       // rs1_data_i 与 rs2_data_i 相等时为 1
);

    // 使能有效时执行相等比较；使能无效时输出固定为 0，
    // 避免非分支指令误触发条件跳转。
    assign Zero_o = en_CMP_i && (rs1_data_i == rs2_data_i);

endmodule
