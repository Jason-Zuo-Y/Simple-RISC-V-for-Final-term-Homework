module ALU(
    input  logic [2:0]  alu_op_type_i,   //三位操作码，出自 CU，决定算数逻辑单元做什么运算
    input  logic        alu_src_1_i,     //算数逻辑单元的第一信号输入选择，0来自寄存器，1来自pc指针（用来计算跳转）
    input  logic        alu_src_2_i,     //算数逻辑单元的第二信号输入选择，0来自寄存器，1来自立即数扩展结果（目的同上）
    input  logic [31:0] alu_reg_1_i,      //算数逻辑单元1号寄存器操作数输入
    input  logic [31:0] alu_reg_2_i,      //2号寄存器操作数输入

    output logic [31:0] alu_res_o,    //算入逻辑单元结果输出
    output logic [1:0]  cmp_o,        //数值比较器结果输出

    input  logic [31:0] extend_imm_i,  //扩展立即数输入
    input  logic [31:0] pc_if_addr_i   //当前pc指针输入
);

endmodule
