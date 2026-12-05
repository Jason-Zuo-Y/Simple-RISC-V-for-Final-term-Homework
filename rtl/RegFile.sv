// 寄存器堆：读操作组合输出，写操作在 clk_i 下降沿完成。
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
    logic [31:0] regs [0:31];
    integer i;
    integer j;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            regs[i] = 32'h0000_0000;
    end

    always_ff @(negedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            for (j = 0; j < 32; j = j + 1)
                regs[j] <= 32'h0000_0000;
        end else begin
            if (reg_write_i && (rd_addr_i != 5'd0))
                regs[rd_addr_i] <= write_data_i;

            regs[0] <= 32'h0000_0000;
        end
    end

    assign rs1_data_o = (rs1_addr_i == 5'd0) ? 32'h0000_0000
                                              : regs[rs1_addr_i];
    assign rs2_data_o = (rs2_addr_i == 5'd0) ? 32'h0000_0000
                                              : regs[rs2_addr_i];
endmodule
