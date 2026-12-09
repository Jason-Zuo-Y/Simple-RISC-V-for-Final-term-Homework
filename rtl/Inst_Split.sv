// 模块：Inst_Split（指令切分器）
// 功能：把 32 位指令按 RISC-V 固定位域切成 opcode / funct3 / funct7 / rs1 / rs2 / rd

// 注：
// 1、切分只与指令的位域位置有关，与指令类型无关，因此是纯组合逻辑；
// 2、I/S/B/J 型立即数的乱序拼图与符号扩展统一放在 ImmGen 中完成，本模块不处理立即数

`timescale 1ns/1ps

module Inst_Split(
    input  logic [31:0] instruction_i,   // 来自指令存储器的 32 位指令
    output logic [6:0]  opcode_o,        // [6:0]   操作码，送控制单元译码
    output logic [2:0]  funct3_o,        // [14:12] 功能码 funct3，区分 R 型运算与分支类型
    output logic [6:0]  funct7_o,        // [31:25] 功能码 funct7，区分 add/sub、and/or
    output logic [4:0]  rs1_addr_o,      // [19:15] 源寄存器 1 地址，送寄存器堆读端口 1
    output logic [4:0]  rs2_addr_o,      // [24:20] 源寄存器 2 地址，送寄存器堆读端口 2
    output logic [4:0]  rd_addr_o        // [11:7]  目的寄存器地址，送寄存器堆写端口
);

    always_comb begin
        opcode_o   = instruction_i[6:0];
        funct3_o   = instruction_i[14:12];
        funct7_o   = instruction_i[31:25];
        rs1_addr_o = instruction_i[19:15];
        rs2_addr_o = instruction_i[24:20];
        rd_addr_o  = instruction_i[11:7];
    end

endmodule
