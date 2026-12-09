// 模块：ImmGen（立即数生成器）
// 功能：根据 opcode 判断指令格式，把乱序的立即数位域拼回连续值，并做符号扩展

// 注：
// 1、R 型指令（add/sub/and/or）没有立即数，输出 0；
// 2、I/S/B/J 四种格式的立即数位域是乱序、且长度不同的，先拼图、再按最高位符号扩展

`timescale 1ns/1ps

module ImmGen(
    input  logic [31:0] instruction_i,   // 来自指令存储器的 32 位指令（指令片段）
    output logic [31:0] imm_o            // 符号扩展后的 32 位立即数
);

    logic [6:0]  opcode_d;               // 用 d 后缀表示参与实现逻辑的中间信号
    logic [11:0] imm_i_d;                // I 型：12 位立即数（未扩展）
    logic [11:0] imm_s_d;                // S 型：12 位立即数（未扩展）
    logic [12:0] imm_b_d;                // B 型：13 位立即数（未扩展，最低位为 0）
    logic [20:0] imm_j_d;                // J 型：21 位立即数（未扩展，最低位为 0）

    always_comb begin
        opcode_d = instruction_i[6:0];

        // 第一步：乱序拼图，把分散的位段接成连续的立即数（此时还没有符号扩展）
        // I 型：[31:20] 共 12 位，本身连续
        imm_i_d = instruction_i[31:20];
        // S 型：[31:25] 在高位、[11:7] 在低位，两段拼起来
        imm_s_d = {instruction_i[31:25], instruction_i[11:7]};
        // B 型：[31] -> [7] -> [30:25] -> [11:8] -> 0，注意 bit0 恒为 0
        imm_b_d = {instruction_i[31], instruction_i[7], instruction_i[30:25], instruction_i[11:8], 1'b0};
        // J 型：[31] -> [19:12] -> [20] -> [30:21] -> 0，注意 bit0 恒为 0
        imm_j_d = {instruction_i[31], instruction_i[19:12], instruction_i[20], instruction_i[30:21], 1'b0};

        // 第二步：按格式做符号扩展；R 型及未实现指令的立即数统一为 0
        case (opcode_d)
            7'b0010011,                  // I 型：addi
            7'b0000011:                  // I 型：lw
                imm_o = {{20{imm_i_d[11]}}, imm_i_d};
            7'b0100011:                  // S 型：sw
                imm_o = {{20{imm_s_d[11]}}, imm_s_d};
            7'b1100011:                  // B 型：beq / bne
                imm_o = {{19{imm_b_d[12]}}, imm_b_d};
            7'b1101111:                  // J 型：jal
                imm_o = {{11{imm_j_d[20]}}, imm_j_d};
            default:                     // R 型（add/sub/and/or）及其他未实现指令
                imm_o = 32'b0;
        endcase
    end

endmodule
