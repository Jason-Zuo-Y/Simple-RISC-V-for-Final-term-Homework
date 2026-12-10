//一个实现的例子，用以提供代码编写的标准

//首先实现PC指针的功能

//明确两点：
//1、时钟上升沿来临，更新pc指针的值
//2、时钟下降沿来临时，更新pc_next的值

module PC_IF(
    input  logic        clk_i,          //对于端口信号，统一在末尾使用 _i 或 _o 标识输入或者输出，便于快速阅读
    input  logic        rst_ni,         //带 n 一般表示低有效；复位习惯低有效，请大家注意
    input  logic        pc_src_i,       //真值表：1，则表示 next_pc 取自算数逻辑单元的结果，0，则自增4；
    input  logic [31:0] alu_res_i,      //算术逻辑单元输出的结果
    output logic [31:0] pc_if_addr_o    //当前周期，得到的 pc 指针的值
);
    logic [31:0] current_pc_q;        //用 q、d 等后缀表示参与实现逻辑的中间信号
    logic [31:0] next_pc_q;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if(!rst_ni) begin
            current_pc_q <= 0;
            next_pc_q    <= 4;
        end else begin
            current_pc_q <= next_pc_q;
        end
    end

    always_ff @(negedge clk_i) begin
        case (pc_src_i)
            1'b0: next_pc_q    <= current_pc_q + 4;
            1'b1: next_pc_q    <= alu_res_i;
            default: next_pc_q <= current_pc_q + 4;
        endcase
    end

    assign pc_if_addr_o = current_pc_q;

endmodule
