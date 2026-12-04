// =====================================================================
// 模块名称：Control (总控单元 / 包工头)
// 语言：SystemVerilog (SV)
// 编码格式：UTF-8
// 规范：输入端口后缀 _i，输出端口后缀 _o
// =====================================================================
module Control (
    // ----- 📥 输入端口 (Input) -----
    input  logic [6:0] Opcode_i,    // 指令操作码 (第 6:0 位)
    input  logic [2:0] funct3_i,    // 功能码 3位 (区分R型运算和分支类型)
    input  logic [6:0] funct7_i,    // 功能码 7位 (主要区分add和sub)
    input  logic       Zero_i,      // 来自【比较器】的信号：1代表两个数相等，0代表不等

    // ----- 📤 输出端口：基础控制信号 (Output) -----
    output logic       RegWrite_o,  // 寄存器写使能：1=允许写回寄存器
    output logic       MemRead_o,   // 内存读使能：1=允许读DMem (只有lw用)
    output logic       MemWrite_o,  // 内存写使能：1=允许写DMem (只有sw用)
    output logic       PCSrc_o,     // 下一条PC选择：0=PC+4, 1=跳转到Target_PC
    
    // ----- 📤 输出端口：结果选择器 (交警的选择牌) -----
    // 000=add, 001=sub, 010=and, 011=or, 100=addi, 101=lw, 110=PC+4
    output logic [2:0] Result_Sel_o, 

    // ----- 📤 输出端口：低功耗特化模块使能信号 (高有效) -----
    output logic       en_ADD_o,    // 叫醒加法器
    output logic       en_SUB_o,    // 叫醒减法器
    output logic       en_AND_o,    // 叫醒与门
    output logic       en_OR_o,     // 叫醒或门
    output logic       en_ADDI_o,   // 叫醒立即数加法器
    output logic       en_CMP_o     // 叫醒比较器
);

    // 定义 RISC-V 的 Opcode 常量 
    localparam logic [6:0] OP_R_TYPE = 7'b0110011; // add, sub, and, or
    localparam logic [6:0] OP_ADDI   = 7'b0010011; // addi
    localparam logic [6:0] OP_LOAD   = 7'b0000011; // lw
    localparam logic [6:0] OP_STORE  = 7'b0100011; // sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne
    localparam logic [6:0] OP_JAL    = 7'b1101111; // jal

    // 采用 SV 的 always_comb，自动推断组合逻辑
    always_comb begin
        // 1. 【防锁存器初始化】默认所有信号为 0
        RegWrite_o   = 1'b0;
        MemRead_o    = 1'b0;
        MemWrite_o   = 1'b0;
        PCSrc_o      = 1'b0;
        Result_Sel_o = 3'b000;
        
        en_ADD_o  = 1'b0;
        en_SUB_o  = 1'b0;
        en_AND_o  = 1'b0;
        en_OR_o   = 1'b0;
        en_ADDI_o = 1'b0;
        en_CMP_o  = 1'b0;

        // 2. 根据 Opcode 开始发牌
        case (Opcode_i)
            
            // ----------------------------------------------------
            // R型指令: add, sub, and, or
            // ----------------------------------------------------
            OP_R_TYPE: begin
                RegWrite_o = 1'b1; // 运算结果要写回寄存器
                
                case (funct3_i)
                    3'b000: begin // 可能是 add 或 sub
                        if (funct7_i == 7'b0000000) begin
                            en_ADD_o     = 1'b1;       // 叫醒加法器
                            Result_Sel_o = 3'b000;     // 交警选加法器结果
                        end else if (funct7_i == 7'b0100000) begin
                            en_SUB_o     = 1'b1;       // 叫醒减法器
                            Result_Sel_o = 3'b001;     // 交警选减法器结果
                        end
                    end
                    
                    3'b111: begin // and
                        en_AND_o     = 1'b1;
                        Result_Sel_o = 3'b010;
                    end
                    
                    3'b110: begin // or
                        en_OR_o      = 1'b1;
                        Result_Sel_o = 3'b011;
                    end
                    default: ; 
                endcase
            end

            // ----------------------------------------------------
            // I型指令: addi
            // ----------------------------------------------------
            OP_ADDI: begin
                RegWrite_o   = 1'b1;
                en_ADDI_o    = 1'b1;       // 叫醒立即数加法器
                Result_Sel_o = 3'b100;     // 选立即数加法器的结果
            end

            // ----------------------------------------------------
            // I型指令: lw (读内存)
            // ----------------------------------------------------
            OP_LOAD: begin
                RegWrite_o   = 1'b1;       // 读出来的数据要写回寄存器
                MemRead_o    = 1'b1;       // 允许读内存
                en_ADDI_o    = 1'b1;       // 叫醒立即数加法器 (去算内存地址)
                Result_Sel_o = 3'b101;     // 选内存吐出来的数据
            end

            // ----------------------------------------------------
            // S型指令: sw (写内存)
            // ----------------------------------------------------
            OP_STORE: begin
                MemWrite_o = 1'b1;         // 允许写内存
                en_ADDI_o  = 1'b1;         // 叫醒立即数加法器 (去算内存地址)
            end

            // ----------------------------------------------------
            // B型指令: beq, bne (条件分支)
            // ----------------------------------------------------
            OP_BRANCH: begin
                en_CMP_o = 1'b1;           // 叫醒比较器
                
                case (funct3_i)
                    3'b000: begin // beq (相等则跳转)
                        PCSrc_o = Zero_i; 
                    end
                    3'b001: begin // bne (不相等则跳转)
                        PCSrc_o = ~Zero_i; 
                    end
                    default: PCSrc_o = 1'b0;
                endcase
            end

            // ----------------------------------------------------
            // J型指令: jal (无条件跳转并链接)
            // ----------------------------------------------------
            OP_JAL: begin
                RegWrite_o   = 1'b1;       // 必须把 PC+4 存回 rd 寄存器
                PCSrc_o      = 1'b1;       // 无条件跳转，下一条 PC 选 Target_PC
                Result_Sel_o = 3'b110;     // 交警选 PC+4 这一路作为写回数据
            end

            default: begin
                // 遇到不认识的指令，所有信号保持默认（全 0）
            end
        endcase
    end

endmodule