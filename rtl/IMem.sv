// 指令存储器：按字节地址读取一条 32 bit 指令。

`timescale 1ns/1ps

module IMem #(
    parameter integer MEM_DEPTH = 256,
    parameter         INIT_FILE = "test.hex"   //仿真初始化机器码在： 仓库根目录/tb/src 下面找
) (
    input  logic [31:0] addr_i,
    output logic [31:0] instruction_o
);
    localparam integer WORD_INDEX_WIDTH = $clog2(MEM_DEPTH);

    logic [31:0] mem [0:MEM_DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_DEPTH; i = i + 1)
            mem[i] = 32'h0000_0013;  // RISC-V NOP
        $readmemh(INIT_FILE, mem);
    end

    // 图中的 Addr 是字节地址，因此去掉最低两位后作为字地址。
    assign instruction_o = mem[addr_i[2 +: WORD_INDEX_WIDTH]];


    // 对某些综合器来说，需要显式"使用"地址里没用到的位，否则会告警。
    // 写法：&{1'b0, addr_i} —— 读到了 addr_i 的每一位，但它与 0 相与，
    // 综合后是常量 0，不产生任何真实逻辑，也不依赖位宽计算（不会出现零宽选择）。
    // 另外信号名里带 "unused"，Verilator 不会报 UNUSEDSIGNAL。
    logic unused_signal;
    assign unused_signal = &{1'b0, addr_i};
endmodule
