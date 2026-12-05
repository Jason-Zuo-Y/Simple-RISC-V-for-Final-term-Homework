`timescale 1ns / 1ps

module tb_CPU();
    // 1. 信号定义（严格遵循 _i / _o 规范）
    logic clk_i;
    logic rst_ni;

    // 2. 实例化顶层模块（端口名必须和图里的要求一致）
    // 若顶层模块叫 CPU_Top，只有时钟和复位是外部输入
    CPU_Top u_CPU_Top (
        .clk_i  (clk_i),
        .rst_ni (rst_ni)
    );

    // 3. 生成时钟 (10ns 周期)
    always #5 clk_i = ~clk_i;

    // 4. 激励与打印逻辑
    initial begin
        // 初始化
        clk_i = 0;
        rst_ni = 0; // 低电平复位

        // 打印表头
        $display("Time\tPC\tInst");
        $monitor("%0t\t%h\t%h", $time, u_CPU_Top.PC_inst.pc_if_addr_o, u_CPU_Top.IMem_inst.inst_o); 
        // 根据实际模块名修改！！！$monitor 会自动打印

        // 释放复位，开始跑程序
        #20 rst_ni = 1;

        // 运行足够长的时间，让 test.hex 里的指令全部跑完
        #1000;
        
        // 结束仿真
        $display("Simulation Finished!");
        $finish;
    end

    // 自动比对逻辑
    // 当仿真跑到一定时间，用 initial 块去检查寄存器堆的值
    initial begin
        // 等到 CPU 跑完指令
        #800; 
        // 如果能找到寄存器堆的路径，可以直接在这里写断言
        // if (u_CPU_Top.RegFile_inst.regs[3] !== 32'd30) $error("x3 值不对！");
    end

endmodule
