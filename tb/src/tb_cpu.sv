`timescale 1ns/1ps

module tb_cpu;

    // 相对路径可作为提交时的默认值（Vivado 仿真目录常为 xxx.sim/sim_1/behav/xsim）
    // 如果跑不通，请自行换成绝对路径
    localparam string HEX_PATH = "test.hex";

    logic clk_i;
    logic rst_ni;

    logic pass_flag = 1'b0;
    logic fail_flag = 1'b0;

    initial begin
        clk_i = 1'b0;
        forever #5 clk_i = ~clk_i;
    end

    CPU_Top #(
        .INIT_FILE (HEX_PATH)
    ) u_cpu (
        .clk_i  (clk_i),
        .rst_ni (rst_ni)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_cpu);
    end

    // 软复位逻辑（保持原有逻辑，仅做清理）
    initial begin
        #1; 
        foreach (u_cpu.RegFile_inst.regs[i]) 
            u_cpu.RegFile_inst.regs[i] = 32'h0;
    end
    //此处添加软复位，为了让波形更好看；若注释掉软复位，未使用寄存器的结果将全部为X（而不是0），与文档才对得上


    // 超时控制（增加自适应机制）    下面这条语句没用到，暂时注释掉
    //int idle_count = 0;
    initial begin
        rst_ni = 1'b0;
        #20 rst_ni = 1'b1;
        
        // 简单自适应：最多等 800ns
        #800; 
        
        if (!fail_flag && !pass_flag) begin
            $error("FAIL: 仿真超时，没有到达死循环 0x38");
            $display("当前 PC = 0x%h, 指令 = 0x%h", u_cpu.Current_PC_w, u_cpu.instruction_w);
            $display("x1=%0d, x2=%0d, x3=%0d, x4=%0d, x5=%0d", 
                u_cpu.RegFile_inst.regs[1], u_cpu.RegFile_inst.regs[2], 
                u_cpu.RegFile_inst.regs[3], u_cpu.RegFile_inst.regs[4], 
                u_cpu.RegFile_inst.regs[5]);
        end
        
        $display("===== Simulation finished =====");
        $finish;
    end

    // 断言检查
    initial begin
        wait(rst_ni == 1'b1);
        forever begin
            @(negedge clk_i); 
            #1; // 延时 1ns 避开 NBA 竞争窗口

            // 1. 黑名单机制
            if (u_cpu.Current_PC_w == 32'h24) begin $error("FAIL: beq 跳转错误，不该执行 0x24"); fail_flag = 1; end
            if (u_cpu.Current_PC_w == 32'h2C) begin $error("FAIL: bne 跳转错误，不该执行 0x2C"); fail_flag = 1; end
            if (u_cpu.Current_PC_w == 32'h34) begin $error("FAIL: jal 跳转错误，不该执行 0x34"); fail_flag = 1; end

            if (fail_flag) continue;

            // 2. 指令校验
            case (u_cpu.Current_PC_w)
                32'h04: if (u_cpu.RegFile_inst.regs[1] !== 32'd10) begin $error("FAIL: x1 != 10, 值=%0d", u_cpu.RegFile_inst.regs[1]); fail_flag = 1; end
                32'h08: if (u_cpu.RegFile_inst.regs[2] !== 32'd20) begin $error("FAIL: x2 != 20, 值=%0d", u_cpu.RegFile_inst.regs[2]); fail_flag = 1; end
                32'h0C: if (u_cpu.RegFile_inst.regs[3] !== 32'd30) begin $error("FAIL: x3 != 30, 值=%0d", u_cpu.RegFile_inst.regs[3]); fail_flag = 1; end
                32'h10: if (u_cpu.RegFile_inst.regs[4] !== 32'd10) begin $error("FAIL: x4 != 10, 值=%0d", u_cpu.RegFile_inst.regs[4]); fail_flag = 1; end
                32'h14: if (u_cpu.RegFile_inst.regs[5] !== 32'd0)  begin $error("FAIL: x5 != 0, 值=%0d", u_cpu.RegFile_inst.regs[5]); fail_flag = 1; end
                32'h18: if (u_cpu.RegFile_inst.regs[6] !== 32'd30) begin $error("FAIL: x6 != 30, 值=%0d", u_cpu.RegFile_inst.regs[6]); fail_flag = 1; end
                
                32'h1C: if (u_cpu.DMem_inst.mem[0] !== 32'd30) begin $error("FAIL: DMem[0] != 30, 值=%0d", u_cpu.DMem_inst.mem[0]); fail_flag = 1; end
                
                32'h20: if (u_cpu.RegFile_inst.regs[7] !== 32'd30) begin $error("FAIL: x7 != 30, 值=%0d", u_cpu.RegFile_inst.regs[7]); fail_flag = 1; end
                
                32'h38: begin
                    if (!pass_flag && !fail_flag) begin
                        if (u_cpu.RegFile_inst.regs[10] !== 32'h34) begin 
                            $error("FAIL: x10 != 0x34, 值=0x%h", u_cpu.RegFile_inst.regs[10]); 
                            fail_flag = 1; 
                        end else begin
                            pass_flag = 1'b1;
                            $display("--------------------------------------------------");
                            $display("PASS: reached dead loop at 0x38, all test cases passed");
                            $display("--------------------------------------------------");
                        end
                    end
                end
            endcase
        end
    end
// 每个有效时钟沿记录一条指令，供 Auto_Check.py 逐拍比对。
integer csv_file;
integer csv_cycle = 0;

initial begin
    csv_file = $fopen("actual.csv", "w");
    if (csv_file == 0)
        $fatal(1, "Cannot open actual.csv");

    $fdisplay(csv_file, "cycle,time_ns,pc,regwrite,rd,wdata");
end

always @(posedge clk_i) begin
    // rst_ni 是低有效复位，等复位释放后才开始记录。
    if ((rst_ni === 1'b1) &&
    (u_cpu.PC_inst.rst_n_sync2 === 1'b1) &&
    (u_cpu.RegFile_inst.rst_n_sync2 === 1'b1)) begin

        // 在时钟沿采样当前 PC 和待写回数据，让它们对应同一条指令。
        // 对于写寄存器的指令，指令的 [11:7] 位就是目标寄存器 rd。
        csv_cycle = csv_cycle + 1;  // 放在满足记录条件的 begin...end 内
// 下一行保留原来的 $fdisplay，第一列传入 csv_cycle。
        $fdisplay(csv_file, "%0d,%0.3f,0x%08h,%0d,%0d,%0d",
                  csv_cycle, $realtime / 1ns,
                  u_cpu.Current_PC_w,
                  u_cpu.RegWrite_w,
                  u_cpu.instruction_w[11:7],
                  $unsigned(u_cpu.WriteData_w));
    end
end

final begin
    if (csv_file != 0)
        $fclose(csv_file);
end

endmodule
