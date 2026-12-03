module Control (
    // ----- ? 输入端口 -----
    input  wire [6:0] Opcode,    // 指令操作码 (第 6:0 位)
    input  wire [2:0] funct3,    // 功能码 3位 (区分R型运算和分支类型)
    input  wire [6:0] funct7,    // 功能码 7位 (主要区分add和sub)
    input  wire       Zero,      // 来自【比较器】的信号：1代表两个数相等，0代表不等

    // ----- ? 输出端口：基础控制信号 -----
    output reg        RegWrite,  // 寄存器写使能：1=允许写回寄存器
    output reg        MemRead,   // 内存读使能：1=允许读DMem (只有lw用)
    output reg        MemWrite,  // 内存写使能：1=允许写DMem (只有sw用)
    output reg        PCSrc,     // 下一条PC选择：0=PC+4, 1=跳转到Target_PC
    
    // ----- ? 输出端口：结果选择器 (交警的选择牌) -----
    // 000=add, 001=sub, 010=and, 011=or, 100=addi, 101=lw, 110=PC+4
    output reg  [2:0] Result_Sel, 

    // ----- ? 输出端口：低功耗特化模块使能信号 (高有效) -----
    output reg        en_ADD,    // 叫醒加法器
    output reg        en_SUB,    // 叫醒减法器
    output reg        en_AND,    // 叫醒与门
    output reg        en_OR,     // 叫醒或门
    output reg        en_ADDI,   // 叫醒立即数加法器
    output reg        en_CMP     // 叫醒比较器
);

    // 定义 RISC-V 的 Opcode 常量 (方便下面代码阅读)
    localparam OP_R_TYPE = 7'b0110011; // add, sub, and, or
    localparam OP_ADDI   = 7'b0010011; // addi
    localparam OP_LOAD   = 7'b0000011; // lw
    localparam OP_STORE  = 7'b0100011; // sw
    localparam OP_BRANCH = 7'b1100011; // beq, bne
    localparam OP_JAL    = 7'b1101111; // jal

    // 采用组合逻辑，只要输入一变化，立刻发牌
    always @(*) begin
        // 1. 【防锁存器初始化】默认所有信号为 0（大家都先休息，不写不读不跳转）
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
            
            // ----------------------------------------------------
            // 【R型指令】: add, sub, and, or
            // ----------------------------------------------------
            OP_R_TYPE: begin
                RegWrite = 1'b1; // 运算结果要写回寄存器
                
                case (funct3)
                    3'b000: begin // 可能是 add 或 sub
                        if (funct7 == 7'b0000000) begin
                            // add
                            en_ADD = 1'b1;       // 叫醒加法器
                            Result_Sel = 3'b000; // 交警选加法器结果
                        end else if (funct7 == 7'b0100000) begin
                            // sub
                            en_SUB = 1'b1;       // 叫醒减法器
                            Result_Sel = 3'b001; // 交警选减法器结果
                        end
                    end
                    
                    3'b111: begin // and
                        en_AND = 1'b1;
                        Result_Sel = 3'b010;
                    end
                    
                    3'b110: begin // or
                        en_OR = 1'b1;
                        Result_Sel = 3'b011;
                    end
                    default: ; 
                endcase
            end

            // ----------------------------------------------------
            // 【I型指令】: addi
            // ----------------------------------------------------
            OP_ADDI: begin
                RegWrite   = 1'b1;
                en_ADDI    = 1'b1;       // 叫醒立即数加法器
                Result_Sel = 3'b100;     // 选立即数加法器的结果
            end

            // ----------------------------------------------------
            // 【I型指令】: lw (读内存)
            // ----------------------------------------------------
            OP_LOAD: begin
                RegWrite   = 1'b1;       // 读出来的数据要写回寄存器
                MemRead    = 1'b1;       // 允许读内存
                en_ADDI    = 1'b1;       // 叫醒立即数加法器 (去算内存地址)
                Result_Sel = 3'b101;     // 选内存吐出来的数据
            end

            // ----------------------------------------------------
            // 【S型指令】: sw (写内存)
            // ----------------------------------------------------
            OP_STORE: begin
                // RegWrite 默认为 0，因为 sw 不需要写回寄存器
                MemWrite = 1'b1;         // 允许写内存
                en_ADDI  = 1'b1;         // 叫醒立即数加法器 (去算内存地址)
            end

            // ----------------------------------------------------
            // 【B型指令】: beq, bne (条件分支)
            // ----------------------------------------------------
            OP_BRANCH: begin
                en_CMP = 1'b1;           // 叫醒比较器
                
                case (funct3)
                    3'b000: begin // beq (相等则跳转)
                        // 如果相等(Zero=1)，则 PCSrc=1 (跳转)；否则=0 (顺序)
                        PCSrc = Zero; 
                    end
                    3'b001: begin // bne (不相等则跳转)
                        // 如果不相等(Zero=0)，则 PCSrc=1；否则=0
                        PCSrc = ~Zero; 
                    end
                    default: PCSrc = 1'b0;
                endcase
            end

            // ----------------------------------------------------
            // 【J型指令】: jal (无条件跳转并链接)
            // ----------------------------------------------------
            OP_JAL: begin
                RegWrite   = 1'b1;       // 必须把 PC+4 存回 rd 寄存器
                PCSrc      = 1'b1;       // 无条件跳转，下一条 PC 选 Target_PC
                Result_Sel = 3'b110;     // 交警选 PC+4 这一路作为写回数据
            end

            default: begin
                // 遇到不认识的指令，所有信号保持默认（全 0）
            end
        endcase
    end

endmodule
