// =====================================================================
// 模块名称：Op_AND （逻辑与运算模块）
// 语言：SystemVerilog
// 功能：对两个 32 位操作数做按位与，供 and 指令使用
// 作者：王永恒
// =====================================================================

`timescale 1ns/1ps

module Op_AND (
    // ----- 输入端口 -----
    input  logic [31:0] rs1_data_i,    // 源操作数 1，来自寄存器堆的 rs1
    input  logic [31:0] rs2_data_i,    // 源操作数 2，来自寄存器堆的 rs2
    input  logic        en_AND_i,      // 使能信号（高有效）：1 工作，0 关闭

    // ----- 输出端口 -----
    output logic [31:0] and_result_o   // 按位与结果，送往结果选择 MUX
);

    // 使能有效时做按位与；使能无效时输出清零，
    // 避免上一拍的旧值残留，干扰结果选择 MUX 的判断
    assign and_result_o = en_AND_i ? (rs1_data_i & rs2_data_i) : 32'd0;

endmodule
