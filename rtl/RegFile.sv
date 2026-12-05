// 寄存器堆：严格对应图中的输入、输出端口。
// 图中没有 clk_i，因此写使能按电平写入的行为模型实现。
module RegFile (
    input  logic [4:0]  rs1_addr_i,
    input  logic [4:0]  rs2_addr_i,
    input  logic [4:0]  rd_addr_i,
    input  logic [31:0] write_data_i,
    input  logic        reg_write_i,
    output logic [31:0] rs1_data_o,
    output logic [31:0] rs2_data_o
);
    logic [31:0] regs [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'h0000_0000;
    end

    always_comb begin
        if (reg_write_i && (rd_addr_i != 5'd0))
            regs[rd_addr_i] = write_data_i;

        regs[0] = 32'h0000_0000;
    end

    assign rs1_data_o = (rs1_addr_i == 5'd0) ? 32'h0000_0000
                                              : regs[rs1_addr_i];
    assign rs2_data_o = (rs2_addr_i == 5'd0) ? 32'h0000_0000
                                              : regs[rs2_addr_i];
endmodule
