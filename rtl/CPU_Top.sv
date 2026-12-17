// =====================================================================
// 模块名称：CPU_Top （顶层集成）
// 语言：SystemVerilog
// 功能：把 17 个底层模块例化为一个 32 位 RISC-V 单周期 CPU，
//       对外只暴露时钟 clk_i 与低有效复位 rst_ni。
// 端口规范：后缀 _i = 输入端口，后缀 _o = 输出端口；内部连线后缀 _w。
//
// 数据通路（对应组内架构图）：
//   PC -> IMem / PC_Add4
//   IMem -> Inst_Split / ImmGen
//   Inst_Split -> RegFile / ImmGen / Control
//   RegFile -> Op_ADD / Op_SUB / Op_AND / Op_OR / Op_ADDI / Op_CMP / DMem(写数据)
//   Op_ADDI 的输出同时作为 DMem 的访存地址（lw / sw）
//   Op_CMP 的 Zero -> Control（beq / bne 决定 PCSrc）
//   MUX_Result 七选一 -> 写回数据 -> RegFile
//   MUX_PC 二选一 -> Next_PC -> PC
//
// 时序约定（见 Design_Guidelines.md 第二节）：
//   PC         上升沿更新 Current_PC
//   RegFile    下降沿写入（x0 恒为 0）
//   DMem       下降沿写入，读为组合输出
//   其余模块全部是纯组合逻辑。
// =====================================================================

`timescale 1ns/1ps

module CPU_Top #(
    // 指令存储器初始化文件；仿真时请把 tb/src/test.hex 放到仿真工作目录，
    // 或者在这里改成绝对路径。
    parameter INIT_FILE = "test.hex"
) (
    input  logic clk_i,   // 时钟
    input  logic rst_ni   // 低电平有效复位
);

    // -----------------------------------------------------------------
    // 内部连线
    // -----------------------------------------------------------------
    logic [31:0] Current_PC_w/*verilator public*/;    // 当前 PC
    logic [31:0] Next_PC_w;       // 下一条 PC（MUX_PC 输出）
    logic [31:0] PC_plus_4_w;     // PC + 4
    logic [31:0] Target_PC_w;     // 分支/跳转目标地址
    logic [31:0] instruction_w/* verilator public */;   // 取出的 32 位指令
    logic [31:0] imm_w;           // 符号扩展后的立即数

    logic [6:0]  opcode_w;        // 操作码
    logic [2:0]  funct3_w;        // funct3
    logic [6:0]  funct7_w;        // funct7
    logic [4:0]  rs1_addr_w;      // 源寄存器 1 地址
    logic [4:0]  rs2_addr_w;      // 源寄存器 2 地址
    logic [4:0]  rd_addr_w;       // 目的寄存器地址

    logic [31:0] rs1_data_w;      // rs1 读出数据
    logic [31:0] rs2_data_w;      // rs2 读出数据
    logic [31:0] WriteData_w;     // 写回数据（MUX_Result 输出）

    // 控制信号
    logic        RegWrite_w;      // 寄存器写使能
    logic        MemRead_w;       // 内存读使能
    logic        MemWrite_w;      // 内存写使能
    logic        PCSrc_w;         // 下一条 PC 选择：0=PC+4，1=Target_PC
    logic [2:0]  Result_Sel_w;    // 写回数据选择

    // 低功耗使能（高有效）
    logic        en_ADD_w;
    logic        en_SUB_w;
    logic        en_AND_w;
    logic        en_OR_w;
    logic        en_ADDI_w;
    logic        en_CMP_w;

    // 运算结果
    logic [31:0] add_result_w;
    logic [31:0] sub_result_w;
    logic [31:0] and_result_w;
    logic [31:0] or_result_w;
    logic [31:0] addi_result_w;   // 同时作为 lw / sw 的访存地址
    logic        Zero_w;          // 比较器输出：相等为 1

    // 访存
    logic [31:0] read_data_w;     // DMem 读出的数据

    // -----------------------------------------------------------------
    // 1. 取指阶段
    // -----------------------------------------------------------------
    PC PC_inst (
        .clk_i        (clk_i),
        .rst_ni       (rst_ni),
        .Next_PC_i    (Next_PC_w),
        .Current_PC_o (Current_PC_w)
    );

    IMem #(
        .INIT_FILE (INIT_FILE)
    ) IMem_inst (
        .addr_i        (Current_PC_w),
        .instruction_o (instruction_w)
    );

    PC_Add4 PC_Add4_inst (
        .Current_PC_i (Current_PC_w),
        .PC_plus_4_o  (PC_plus_4_w)
    );

    // -----------------------------------------------------------------
    // 2. 译码阶段
    // -----------------------------------------------------------------
    Inst_Split Inst_Split_inst (
        .instruction_i (instruction_w),
        .opcode_o      (opcode_w),
        .funct3_o      (funct3_w),
        .funct7_o      (funct7_w),
        .rs1_addr_o    (rs1_addr_w),
        .rs2_addr_o    (rs2_addr_w),
        .rd_addr_o     (rd_addr_w)
    );

    ImmGen ImmGen_inst (
        .instruction_i (instruction_w),
        .imm_o         (imm_w)
    );

    RegFile RegFile_inst (
        .clk_i        (clk_i),
        .rst_ni       (rst_ni),
        .rs1_addr_i   (rs1_addr_w),
        .rs2_addr_i   (rs2_addr_w),
        .rd_addr_i    (rd_addr_w),
        .write_data_i (WriteData_w),
        .reg_write_i  (RegWrite_w),
        .rs1_data_o   (rs1_data_w),
        .rs2_data_o   (rs2_data_w)
    );

    // -----------------------------------------------------------------
    // 3. 控制单元（总控）
    // -----------------------------------------------------------------
    Control Control_inst (
        .Opcode_i     (opcode_w),
        .funct3_i     (funct3_w),
        .funct7_i     (funct7_w),
        .Zero_i       (Zero_w),
        .RegWrite_o   (RegWrite_w),
        .MemRead_o    (MemRead_w),
        .MemWrite_o   (MemWrite_w),
        .PCSrc_o      (PCSrc_w),
        .Result_Sel_o (Result_Sel_w),
        .en_ADD_o     (en_ADD_w),
        .en_SUB_o     (en_SUB_w),
        .en_AND_o     (en_AND_w),
        .en_OR_o      (en_OR_w),
        .en_ADDI_o    (en_ADDI_w),
        .en_CMP_o     (en_CMP_w)
    );

    // -----------------------------------------------------------------
    // 4. 执行阶段：六个特化运算模块并行，由使能决定谁真正工作
    // -----------------------------------------------------------------
    Op_ADD Op_ADD_inst (
        .rs1_data_i  (rs1_data_w),
        .rs2_data_i  (rs2_data_w),
        .en_ADD_i    (en_ADD_w),
        .add_result_o(add_result_w)
    );

    Op_SUB Op_SUB_inst (
        .rs1_data_i  (rs1_data_w),
        .rs2_data_i  (rs2_data_w),
        .en_SUB_i    (en_SUB_w),
        .sub_result_o(sub_result_w)
    );

    Op_AND Op_AND_inst (
        .rs1_data_i  (rs1_data_w),
        .rs2_data_i  (rs2_data_w),
        .en_AND_i    (en_AND_w),
        .and_result_o(and_result_w)
    );

    Op_OR Op_OR_inst (
        .rs1_data_i  (rs1_data_w),
        .rs2_data_i  (rs2_data_w),
        .en_OR_i     (en_OR_w),
        .or_result_o (or_result_w)
    );

    // addi / lw / sw 共用：rs1 + imm，结果既作运算结果也作访存地址
    Op_ADDI Op_ADDI_inst (
        .en_ADDI_i    (en_ADDI_w),
        .rs1_data_i   (rs1_data_w),
        .Imm_i        (imm_w),
        .addi_result_o(addi_result_w)
    );

    Op_CMP Op_CMP_inst (
        .rs1_data_i (rs1_data_w),
        .rs2_data_i (rs2_data_w),
        .en_CMP_i   (en_CMP_w),
        .Zero_o     (Zero_w)
    );

    // -----------------------------------------------------------------
    // 5. 访存阶段
    // -----------------------------------------------------------------
    DMem DMem_inst (
        .clk_i        (clk_i),
        .addr_i       (addi_result_w),   // lw / sw 的地址 = rs1 + imm
        .write_data_i (rs2_data_w),      // sw 存的是 rs2 的数据
        .mem_read_i   (MemRead_w),
        .mem_write_i  (MemWrite_w),
        .read_data_o  (read_data_w)
    );

    // -----------------------------------------------------------------
    // 6. 写回选路
    //   000=add 001=sub 010=and 011=or 100=addi 101=DMem 110=PC+4
    // -----------------------------------------------------------------
    MUX_Result MUX_Result_inst (
        .Result_Sel_i (Result_Sel_w),
        .add_result_i (add_result_w),
        .sub_result_i (sub_result_w),
        .and_result_i (and_result_w),
        .or_result_i  (or_result_w),
        .addi_result_i(addi_result_w),
        .ReadData_i   (read_data_w),
        .PC_plus_4_i  (PC_plus_4_w),
        .WriteData_o  (WriteData_w)
    );

    // -----------------------------------------------------------------
    // 7. 分支/跳转目标地址与下一条 PC
    // -----------------------------------------------------------------
    PC_Target_Add PC_Target_Add_inst (
        .Current_PC_i (Current_PC_w),
        .Imm_i        (imm_w),
        .Target_PC_o  (Target_PC_w)
    );

    MUX_PC MUX_PC_inst (
        .PCSrc_i     (PCSrc_w),
        .PC_plus_4_i (PC_plus_4_w),
        .Target_PC_i (Target_PC_w),
        .Next_PC_o   (Next_PC_w)
    );

endmodule
