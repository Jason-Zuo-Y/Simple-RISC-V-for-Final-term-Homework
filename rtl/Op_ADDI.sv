// Module: Op_ADDI
// 功能：ADDI指令加法器，计算 rs1 + 立即数Imm
// 端口规范：_i = input，_o = output
module Op_ADDI (
    input  logic        clk_i,
    input  logic        rst_n_i,
    input  logic        en_ADDI_i,
    input  logic [31:0] rs1_data_i,
    input  logic [31:0] Imm_i,
    output logic [31:0] addi_result_o
);

always_comb begin
    if(en_ADDI_i) begin
        addi_result_o = rs1_data_i + Imm_i;
    end
    else begin
        addi_result_o = 32'd0;
    end
end

endmodule
