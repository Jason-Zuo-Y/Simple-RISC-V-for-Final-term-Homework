// 寄存器堆：读操作组合输出，写操作在 clk_i 下降沿完成。

`timescale 1ns/1ps

module RegFile (
    input  logic        clk_i,
    input  logic        rst_ni,
    input  logic [4:0]  rs1_addr_i,
    input  logic [4:0]  rs2_addr_i,
    input  logic [4:0]  rd_addr_i,
    input  logic [31:0] write_data_i,
    input  logic        reg_write_i,
    output logic [31:0] rs1_data_o,
    output logic [31:0] rs2_data_o
);
    logic [31:0] regs [0:31]/*verilator public*/;

    logic rst_n_sync1;
    logic rst_n_sync2;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if(!rst_ni) begin
            rst_n_sync1 <= 1'b0;
            rst_n_sync2 <= 1'b0;
        end else begin
            rst_n_sync1 <= rst_ni;
            rst_n_sync2 <= rst_n_sync1;
        end
    end

    // 异步复位、同步释放写操作
    always_ff @(negedge clk_i or negedge rst_n_sync2) begin
        if (!rst_n_sync2) begin
            regs[0] <= 32'h0000_0000;
        end else if (reg_write_i && (rd_addr_i != 5'd0)) begin
            // 只有在写使能有效，且不是写 x0 时，才真正写入。在RISC-V标准下，x0寄存器作为“弃置”语义存在。
            regs[rd_addr_i] <= write_data_i;
        end
    end

    // 组合逻辑读操作，强行保护 x0 永远为 0
    assign rs1_data_o = (rs1_addr_i == 5'd0) ? 32'h0000_0000 : regs[rs1_addr_i];
    assign rs2_data_o = (rs2_addr_i == 5'd0) ? 32'h0000_0000 : regs[rs2_addr_i];
endmodule
