// =====================================================================
// 模块名称：Control (总控单元 / 包工头)
// 语言：SystemVerilog (SV)
// 编码格式：UTF-8
// 功能：接收指令操作码，发出所有控制信号和低功耗使能信号
// =====================================================================
module Control (
    // ----- 📥 输入端口 -----
    input  logic [6:0] Opcode,    // 指令操作码 (第 6:0 位)
    input  logic [2:0] funct3,    // 功能码 3位 (区分R型运算和分支类型)
    input  logic [6:0] funct7,    // 功能码 7位 (主要区分add和sub)
    input  logic       Zero,      // 来自【比较器】的信号：1代表两个数相等，0代表不等

    // ----- 📤 输出端口：基础控制信号 -----
    output logic       RegWrite,  // 寄存器写使能：1=允许写回寄存器
    output logic       MemRead,   // 内存读使能：1=允许读DMem (只有lw用)
    output logic       MemWrite,  // 内存写使能：1=允许写DMem (只有sw用)
    output logic       PCSrc,     // 下一条PC选择：0=PC+4, 1=跳转到Target_PC
    
    // ----- 📤 输出端口：结果选择器 (交警的选择牌) -----
    // 000=add, 001=sub, 010=and, 011=or, 100=addi, 101=lw, 110=PC+4
    output logic [2:0] Result_Sel, 

    // ----- 📤 输出端口：低功耗特化模块使能信号 (高有效) -----
    output logic       en_ADD,    // 叫醒加法器
    output logic       en_SUB,    // 叫醒减法器
    output logic       en_AND,    // 叫醒与门
    output logic       en_OR,     // 叫醒或门
    output logic       en_ADDI,   // 叫醒立即数加法器
    output logic       en_CMP     // 叫醒比较器
);

    // 定义 RISC-V 的 Opcode 常量 (使用 SV 支持的 localparam)
    localparam logic [6:0] OP_R_TYPE = 7'b0110011; // add, sub, and, or
    localparam logic [6:0] OP_ADDI   = 7'b0010011; // addi
    localparam logic [6:0] OP_LOAD   = 7'b0000011; // lw
    localparam logic [6:0] OP_STORE  = 7'b0100011; // sw
    localparam logic [6:0] OP_BRANCH = 7'b1100011; // beq, bne
    localparam logic [6:0] OP_JAL    = 7'b1101111; // jal

    // 采用 SV 的 always_comb，自动推断组合逻辑
    always_comb begin
        // 1. 【防锁存器初始化】默认所有信号为 0
        RegWrite   = 1'b0;
        MemRead    = 1'b0;
        MemWrite   = 1'b0;
        PCSrc      = 1'b0;
        Result_Sel = 3'b000;
        
        en_ADD  = 1'b0;
        en_SUB  = 1'b0;
        en_AND  = 1'b0;
        en_OR   = 1'b0;
        en_ADDI = 1'b0;
        en_CMP  = 1'b0;

        // 2. 根据 Opcode 开始发牌
        case (Opcode)
            
            // R型指令: add, sub, and, or
            OP_R_TYPE: begin
                RegWrite = 1'b1; 
                case (funct3)
                    3'b000: begin 
                        if (funct7 == 7'b0000000) begin
                            en_ADD = 1'b1;       // add
                            Result_Sel = 3'b000; 
                        end else if (funct7 == 7'b0100000) begin
                            en_SUB = 1'b1;       // sub
                            Result_Sel = 3'b001; 
                        end
                    end
                    3'b111: begin 
                        en_AND = 1'b1;           // and
                        Result_Sel = 3'b010;
                    end
                    3'b110: begin 
                        en_OR = 1'b1;            // or
                        Result_Sel = 3'b011;
                    end
                    default: ;
                endcase
            end

            // I型指令: addi
            OP_ADDI: begin
                RegWrite   = 1'b1;
                en_ADDI    = 1'b1;       
                Result_Sel = 3'b100;     
            end

            // I型指令: lw
            OP_LOAD: begin
                RegWrite   = 1'b1;       
                MemRead    = 1'b1;       
                en_ADDI    = 1'b1;       
                Result_Sel = 3'b101;     
            end

            // S型指令: sw
            OP_STORE: begin
                MemWrite = 1'b1;         
                en_ADDI  = 1'b1;         
            end

            // B型指令: beq, bne
            OP_BRANCH: begin
                en_CMP = 1'b1;           
                case (funct3)
                    3'b000: PCSrc = Zero;    // beq
                    3'b001: PCSrc = ~Zero;   // bne
                    default: PCSrc = 1'b0;
                endcase
            end

            // J型指令: jal
            OP_JAL: begin
                RegWrite   = 1'b1;       
                PCSrc      = 1'b1;       
                Result_Sel = 3'b110;     
            end

            default: begin
                // 默认保持全 0
            end
        endcase
    end

endmodule