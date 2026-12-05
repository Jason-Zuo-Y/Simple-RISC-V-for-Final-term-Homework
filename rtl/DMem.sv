// 数据存储器：读操作组合输出，写操作在 clk_i 下降沿完成。
module DMem #(
    parameter integer MEM_DEPTH = 256
) (
    input  logic        clk_i,
    input  logic        rst_ni,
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

    always_ff @(negedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            for (i = 0; i < MEM_DEPTH; i = i + 1)
                mem[i] <= 32'h0000_0000;
        end else if (mem_write_i) begin
            mem[word_addr] <= write_data_i;
        end
    end

    assign read_data_o = mem_read_i
                       ? mem[word_addr]
                       : 32'h0000_0000;
endmodule

