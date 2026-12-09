// 模块名称: Op_ADDI
// 功能: RISC-V单周期CPU中ADDI指令的组合加法器
//       运算公式：加法结果 = rs1读出数据 + 符号扩展后的立即数
// 端口规范: 后缀 _i = 输入端口，后缀 _o = 输出端口
// 说明: 纯组合逻辑模块，不需要时钟、复位信号

`timescale 1ns/1ps

module Op_ADDI (
    input  logic        en_ADDI_i,   // ADDI运算使能信号
    input  logic [31:0] rs1_data_i,  // 从rs1源寄存器读取的数据
    input  logic [31:0] Imm_i,       // 经过符号扩展的立即数
    output logic [31:0] addi_result_o// ADDI加法运算输出结果
);

always_comb begin
    if(en_ADDI_i) begin
        addi_result_o = rs1_data_i + Imm_i; // 使能有效，执行加法计算
    end
    else begin
        addi_result_o = 32'd0;              // 使能无效，输出置0
    end
end

endmodule
