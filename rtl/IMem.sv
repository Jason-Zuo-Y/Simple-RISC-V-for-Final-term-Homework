// 指令存储器：按字节地址读取一条 32 bit 指令。
module IMem #(
    parameter integer MEM_DEPTH = 256,
    parameter         INIT_FILE = "program.hex"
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
endmodule
