// 数据存储器：严格对应图中的输入、输出端口。
// 图中没有 clk_i，因此 MemWrite 按电平写入的行为模型实现。
module DMem #(
    parameter integer MEM_DEPTH = 256
) (
    input  logic [31:0] addr_i,
    input  logic [31:0] write_data_i,
    input  logic        mem_read_i,
    input  logic        mem_write_i,
    output logic [31:0] read_data_o
);
    localparam integer WORD_INDEX_WIDTH = $clog2(MEM_DEPTH);

    logic [31:0] mem [0:MEM_DEPTH-1];
    logic [WORD_INDEX_WIDTH-1:0] word_addr;
    integer i;

    initial begin
        for (i = 0; i < MEM_DEPTH; i = i + 1)
            mem[i] = 32'h0000_0000;
    end

    assign word_addr = addr_i[2 +: WORD_INDEX_WIDTH];

    always_comb begin
        if (mem_write_i)
            mem[word_addr] = write_data_i;

        read_data_o = mem_read_i
                    ? mem[word_addr]
                    : 32'h0000_0000;
    end
endmodule
