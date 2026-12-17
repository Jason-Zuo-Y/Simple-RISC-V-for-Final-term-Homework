// 数据存储器：读操作组合输出，写操作在 clk_i 下降沿完成。

`timescale 1ns/1ps

module DMem #(
    parameter integer MEM_DEPTH = 256
) (
    input  logic        clk_i,
    // 移除了 rst_ni，内存不需要复位
    input  logic [31:0] addr_i,
    input  logic [31:0] write_data_i,
    input  logic        mem_read_i,
    input  logic        mem_write_i,
    output logic [31:0] read_data_o
);
    localparam integer WORD_INDEX_WIDTH = $clog2(MEM_DEPTH);

    logic [31:0] mem [0:MEM_DEPTH-1]/* verilator public */;
    logic [WORD_INDEX_WIDTH-1:0] word_addr;

    assign word_addr = addr_i[2 +: WORD_INDEX_WIDTH];

    // 写操作使用同步写（下降沿，配合单周期CPU数据稳定）
    always_ff @(negedge clk_i) begin
        if (mem_write_i) begin
            mem[word_addr] <= write_data_i;
        end
    end

    // 读操作是组合逻辑
    assign read_data_o = mem_read_i ? mem[word_addr] : 32'h0000_0000;

    
    // 对某些综合器来说，需要显式"使用"地址里没用到的位，否则会告警。
    // 写法：&{1'b0, addr_i} —— 读到了 addr_i 的每一位，但它与 0 相与，
    // 综合后是常量 0，不产生任何真实逻辑，也不依赖位宽计算（不会出现零宽选择）。
    // 另外信号名里带 "unused"，Verilator 不会报 UNUSEDSIGNAL。
    logic unused_signal;
    assign unused_signal = &{1'b0, addr_i};
endmodule
