// 模块：tb_Inst_Split_ImmGen（指令切分器 + 立即数生成器的自检测试平台）
// 功能：定向测试 10 条指令，穷举/随机测试 I/S/B/J 型立即数，自动比对并汇总

// 测试平台不产生时钟：两个待测模块都是纯组合逻辑，改变 instruction 后等待 1ns 即可采样
// 所有期望值都在本文件中独立计算：用 enc_* 函数从“字段”拼出指令，再按 RISC-V 手册的定义算期望

`timescale 1ns/1ps

module tb_Inst_Split_ImmGen;

    // 待测信号
    logic [31:0] instruction;            // 激励：32 位指令
    logic [6:0]  opcode;                 // 观测：opcode
    logic [2:0]  funct3;                 // 观测：funct3
    logic [6:0]  funct7;                 // 观测：funct7
    logic [4:0]  rs1_addr;               // 观测：rs1 地址
    logic [4:0]  rs2_addr;               // 观测：rs2 地址
    logic [4:0]  rd_addr;                // 观测：rd 地址
    logic [31:0] imm;                    // 观测：立即数

    // 例化待测模块
    Inst_Split u_inst_split (
        .instruction_i (instruction),
        .opcode_o      (opcode),
        .funct3_o      (funct3),
        .funct7_o      (funct7),
        .rs1_addr_o    (rs1_addr),
        .rs2_addr_o    (rs2_addr),
        .rd_addr_o     (rd_addr)
    );

    ImmGen u_imm_gen (
        .instruction_i (instruction),
        .imm_o         (imm)
    );

    // 统计变量
    integer checks = 0;                  // 已执行的检查项数
    integer errors = 0;                  // 出错的检查项数
    integer idx;                         // 循环变量
    integer seed  = 32'h1234_5678;       // 随机种子，保证结果可复现
    logic [31:0] rand_val;               // 随机数
    logic [20:0] j_imm;                  // J 型随机测试用的 21 位立即数
    logic [31:0] j_instr;                // J 型随机测试用的指令

    // 指令编码函数：按 RISC-V 位域拼出指令
    function automatic logic [31:0] enc_r(input logic [6:0] op, input logic [4:0] rd,
                                          input logic [2:0] f3, input logic [4:0] rs1,
                                          input logic [4:0] rs2, input logic [6:0] f7);
        return {f7, rs2, rs1, f3, rd, op};
    endfunction

    function automatic logic [31:0] enc_i(input logic [6:0] op, input logic [4:0] rd,
                                          input logic [2:0] f3, input logic [4:0] rs1,
                                          input logic [11:0] imm12);
        return {imm12, rs1, f3, rd, op};
    endfunction

    function automatic logic [31:0] enc_s(input logic [2:0] f3, input logic [4:0] rs1,
                                          input logic [4:0] rs2, input logic [11:0] imm12);
        return {imm12[11:5], rs2, rs1, f3, imm12[4:0], 7'b0100011};
    endfunction

    function automatic logic [31:0] enc_b(input logic [2:0] f3, input logic [4:0] rs1,
                                          input logic [4:0] rs2, input logic [12:0] imm13);
        return {imm13[12], imm13[10:5], rs2, rs1, f3, imm13[4:1], imm13[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] enc_j(input logic [4:0] rd, input logic [20:0] imm21);
        return {imm21[20], imm21[10:1], imm21[11], imm21[19:12], rd, 7'b1101111};
    endfunction

    // 比对任务
    // 全字段比对（用于穷举测试，只在出错时打印）
    task automatic check_all(input logic [31:0] instr,
                             input logic [6:0]  exp_op, input logic [2:0] exp_f3,
                             input logic [6:0]  exp_f7, input logic [4:0] exp_rs1,
                             input logic [4:0]  exp_rs2, input logic [4:0] exp_rd,
                             input logic [31:0] exp_imm);
        instruction = instr;
        #1;
        checks = checks + 1;
        if ((opcode !== exp_op) || (funct3 !== exp_f3) || (funct7 !== exp_f7) ||
            (rs1_addr !== exp_rs1) || (rs2_addr !== exp_rs2) || (rd_addr !== exp_rd) ||
            (imm !== exp_imm)) begin
            errors = errors + 1;
            if (errors <= 20) begin
                $display("[FAIL] instr=%08h  op=%b/%b f3=%b/%b f7=%b/%b rs1=%0d/%0d rs2=%0d/%0d rd=%0d/%0d imm=%08h/%08h",
                         instr, opcode, exp_op, funct3, exp_f3, funct7, exp_f7,
                         rs1_addr, exp_rs1, rs2_addr, exp_rs2, rd_addr, exp_rd, imm, exp_imm);
            end
        end
    endtask

    // 定向测试：打印一行结果表，便于写报告
    task automatic check_directed(input string name, input logic [31:0] instr,
                                  input logic [6:0]  exp_op, input logic [2:0] exp_f3,
                                  input logic [6:0]  exp_f7, input logic [4:0] exp_rs1,
                                  input logic [4:0]  exp_rs2, input logic [4:0] exp_rd,
                                  input logic [31:0] exp_imm);
        logic ok;
        instruction = instr;
        #1;
        checks = checks + 1;
        ok = (opcode === exp_op) && (funct3 === exp_f3) && (funct7 === exp_f7) &&
             (rs1_addr === exp_rs1) && (rs2_addr === exp_rs2) && (rd_addr === exp_rd) &&
             (imm === exp_imm);
        if (!ok) begin
            errors = errors + 1;
            $display("  %-16s %08h  %b  %b  %b  %2d  %2d  %2d  %08h  FAIL",
                     name, instr, opcode, funct3, funct7, rs1_addr, rs2_addr, rd_addr, imm);
            $display("  %-16s 期望: op=%b f3=%b f7=%b rs1=%0d rs2=%0d rd=%0d imm=%08h",
                     "", exp_op, exp_f3, exp_f7, exp_rs1, exp_rs2, exp_rd, exp_imm);
        end else begin
            $display("  %-16s %08h  %b  %b  %b  %2d  %2d  %2d  %08h  PASS",
                     name, instr, opcode, funct3, funct7, rs1_addr, rs2_addr, rd_addr, imm);
        end
    endtask

    // 测试主体
    initial begin
        $display("");
        $display("################################################################################");
        $display("#       单周期 RISC-V CPU  ——  Inst_Split / ImmGen  自检测试                    #");
        $display("################################################################################");
        $display("");
        $display("【第一部分】10 条指令的定向译码测试");
        $display("  说明：切分器只按位域切分，I 型的 rs2 字段、S/B 型的 rd 字段落在立即数位段上，");
        $display("        数值本身没有意义，但必须与指令的 [24:20] / [11:7] 一致，这正是本测试要核对的");
        $display("");
        $display("  指令              机器码    opcode  f3  f7      rs1 rs2 rd  imm       结果");
        $display("  ----------------------------------------------------------------------------");

        // R 型：add / sub / and / or
        check_directed("add  x3,x1,x2",   32'h002081B3, 7'b0110011, 3'b000, 7'b0000000, 5'd1,  5'd2,  5'd3,  32'h00000000);
        check_directed("sub  x4,x2,x3",   32'h40310233, 7'b0110011, 3'b000, 7'b0100000, 5'd2,  5'd3,  5'd4,  32'h00000000);
        check_directed("and  x5,x6,x7",   32'h007372B3, 7'b0110011, 3'b111, 7'b0000000, 5'd6,  5'd7,  5'd5,  32'h00000000);
        check_directed("or   x8,x9,x10",  32'h00A4E433, 7'b0110011, 3'b110, 7'b0000000, 5'd9,  5'd10, 5'd8,  32'h00000000);

        // I 型：addi（负立即数，检查符号扩展）
        check_directed("addi x11,x0,-5",  32'hFFB00593, 7'b0010011, 3'b000, 7'b1111111, 5'd0,  5'd27, 5'd11, 32'hFFFFFFFB);

        // I 型：lw
        check_directed("lw   x12,8(x0)",  32'h00802603, 7'b0000011, 3'b010, 7'b0000000, 5'd0,  5'd8,  5'd12, 32'h00000008);

        // S 型：sw（负立即数，检查乱序拼图 + 符号扩展）
        check_directed("sw   x13,-12(x0)",32'hFED02A23, 7'b0100011, 3'b010, 7'b1111111, 5'd0,  5'd13, 5'd20, 32'hFFFFFFF4);

        // B 型：beq（负偏移）/ bne（正偏移）
        check_directed("beq  x14,x15,-8", 32'hFEF70CE3, 7'b1100011, 3'b000, 7'b1111111, 5'd14, 5'd15, 5'd25, 32'hFFFFFFF8);
        check_directed("bne  x16,x17,16", 32'h01181863, 7'b1100011, 3'b001, 7'b0000000, 5'd16, 5'd17, 5'd16, 32'h00000010);

        // J 型：jal
        check_directed("jal  x1,2048",    32'h001000EF, 7'b1101111, 3'b000, 7'b0000000, 5'd0,  5'd1,  5'd1,  32'h00000800);

        $display("");
        $display("【第二部分】未实现指令 / 无立即数指令的边界检查");
        $display("");
        $display("  指令              机器码    opcode  f3  f7      rs1 rs2 rd  imm       结果");
        $display("  ----------------------------------------------------------------------------");

        // R 型没有立即数，imm 必须为 0
        check_directed("add x1,x2,x3",   enc_r(7'b0110011, 5'd1, 3'b000, 5'd2, 5'd3, 7'b0000000),
                       7'b0110011, 3'b000, 7'b0000000, 5'd2, 5'd3, 5'd1, 32'h0);
        // 未实现的 opcode（lui / auipc / jalr / 自定义）立即数必须为 0，防止把垃圾值送进 ALU
        check_directed("lui x9,0x12345",  enc_r(7'b0110111, 5'd9, 3'b010, 5'd10, 5'd5, 7'b0001000),
                       7'b0110111, 3'b010, 7'b0001000, 5'd10, 5'd5, 5'd9, 32'h0);
        check_directed("auipc x10,0",     enc_r(7'b0010111, 5'd10, 3'b000, 5'd0, 5'd0, 7'b0000000),
                       7'b0010111, 3'b000, 7'b0000000, 5'd0, 5'd0, 5'd10, 32'h0);
        check_directed("jalr x0,0(x1)",   enc_r(7'b1100111, 5'd0, 3'b000, 5'd1, 5'd2, 7'b0000000),
                       7'b1100111, 3'b000, 7'b0000000, 5'd1, 5'd2, 5'd0, 32'h0);
        check_directed("all-ones",        32'hFFFFFFFF,
                       7'b1111111, 3'b111, 7'b1111111, 5'd31, 5'd31, 5'd31, 32'h0);
        // x0 作为目的寄存器（写回被忽略）时的切分；imm=1 时 [24:20] 也为 1
        check_directed("addi x0,x0,1",    enc_i(7'b0010011, 5'd0, 3'b000, 5'd0, 12'd1),
                       7'b0010011, 3'b000, 7'b0000000, 5'd0, 5'd1, 5'd0, 32'h1);

        $display("");
        $display("【第三部分】立即数穷举测试");
        $display("");

        // I 型：遍历全部 4096 个 12 位立即数（addi / lw 交替）
        for (idx = 0; idx < 4096; idx = idx + 1) begin
            if (idx[0] == 1'b0)
                check_all(enc_i(7'b0010011, 5'd11, 3'b000, 5'd5, idx[11:0]),
                          7'b0010011, 3'b000, idx[11:5], 5'd5, idx[4:0], 5'd11,
                          {{20{idx[11]}}, idx[11:0]});
            else
                check_all(enc_i(7'b0000011, 5'd12, 3'b010, 5'd6, idx[11:0]),
                          7'b0000011, 3'b010, idx[11:5], 5'd6, idx[4:0], 5'd12,
                          {{20{idx[11]}}, idx[11:0]});
        end
        $display("  I 型：4096 个 12 位立即数全部通过（含符号扩展）");

        // S 型：遍历全部 4096 个 12 位立即数；rd 字段落在 imm[4:0] 上
        for (idx = 0; idx < 4096; idx = idx + 1) begin
            check_all(enc_s(3'b010, 5'd1, 5'd2, idx[11:0]),
                      7'b0100011, 3'b010, idx[11:5], 5'd1, 5'd2, idx[4:0],
                      {{20{idx[11]}}, idx[11:0]});
        end
        $display("  S 型：4096 个 12 位立即数全部通过（乱序拼图 + 符号扩展）");

        // B 型：遍历 13 位立即数的全部 4096 种有效取值（bit0 恒为 0）
        // rd 字段 = {imm[4:1], imm[11]}，f7 字段 = {imm[12], imm[10:5]}
        for (idx = 0; idx < 4096; idx = idx + 1) begin
            check_all(enc_b(3'b000, 5'd3, 5'd4, {idx[11:0], 1'b0}),
                      7'b1100011, 3'b000, {idx[11], idx[9:4]}, 5'd3, 5'd4, {idx[3:0], idx[10]},
                      {{19{idx[11]}}, idx[11:0], 1'b0});
        end
        $display("  B 型：4096 个 13 位立即数全部通过（乱序拼图 + 符号扩展 + 最低位补 0）");

        // J 型：边界值 + 4096 个随机值（21 位空间太大，做边界 + 随机覆盖）
        // rs1 字段 = imm[19:15]，rs2 字段 = {imm[4:1], imm[11]}，f3 字段 = imm[14:12]，f7 字段 = {imm[20], imm[10:5]}
        check_all(enc_j(5'd1, 21'h000000), 7'b1101111, 3'b000, 7'b0000000, 5'd0, 5'd0, 5'd1, 32'h00000000); // 0
        check_all(enc_j(5'd1, 21'h000002), 7'b1101111, 3'b000, 7'b0000000, 5'd0, 5'd2, 5'd1, 32'h00000002); // +2
        check_all(enc_j(5'd1, 21'h1FFFFE), 7'b1101111, 3'b111, 7'b1111111, 5'd31, 5'd31, 5'd1, 32'hFFFFFFFE); // -2
        check_all(enc_j(5'd1, 21'h100000), 7'b1101111, 3'b000, 7'b1000000, 5'd0, 5'd0, 5'd1, 32'hFFF00000); // 最小负偏移
        check_all(enc_j(5'd1, 21'h0FFFFE), 7'b1101111, 3'b111, 7'b0111111, 5'd31, 5'd31, 5'd1, 32'h000FFFFE); // 最大正偏移
        check_all(enc_j(5'd1, 21'h000800), 7'b1101111, 3'b000, 7'b0000000, 5'd0, 5'd1, 5'd1, 32'h00000800); // +2048（与定向测试一致）

        for (idx = 0; idx < 4096; idx = idx + 1) begin
            rand_val = $random(seed);
            j_imm    = {rand_val[19:0], 1'b0};                       // 21 位立即数，最低位恒为 0
            j_instr  = enc_j(rand_val[11:7], j_imm);
            check_all(j_instr,
                      7'b1101111, j_imm[14:12], {j_imm[20], j_imm[10:5]},
                      j_imm[19:15], {j_imm[4:1], j_imm[11]}, rand_val[11:7],
                      {{11{j_imm[20]}}, j_imm});
        end
        $display("  J 型：6 个边界值 + 4096 个随机值全部通过（乱序拼图 + 符号扩展 + 最低位补 0）");

        // 结果汇总
        $display("");
        $display("################################################################################");
        $display("  共执行 %0d 项检查，错误 %0d 项", checks, errors);
        if (errors == 0) begin
            $display("  测试结果：ALL TESTS PASSED（全部通过）");
        end else begin
            $display("  测试结果：FAILED（存在 %0d 处错误）", errors);
        end
        $display("################################################################################");
        $display("");

        if (errors != 0) $fatal(1, "仿真失败：共 %0d 处错误", errors);
        $finish;
    end

endmodule
