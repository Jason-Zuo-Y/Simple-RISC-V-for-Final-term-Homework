`timescale 1ns/1ps

module cputb;
logic clk_i;
logic rst_ni;

CPU_Top u_cpu (
    .clk_i  (clk_i),
    .rst_ni (rst_ni)
);

// 时钟：10 ns周期
initial begin
    clk_i = 1'b0;
    forever #5 clk_i = ~clk_i;
end

// 导出波形
initial begin
    $dumpfile("wave.vcd");
    $dumpvars(0, cputb);
end

// 监控打印
initial begin
    $monitor("Time=%0t | PC=0x%h | x1=%0d | x2=%0d | x3=%0d | x4=%0d | x5=%0d | x6=%0d | x7=%0d | x10=%0d | DMem[0]=%0d",
        $time,
        u_cpu.Current_PC_w,
        u_cpu.RegFile_inst.regs[1],
        u_cpu.RegFile_inst.regs[2],
        u_cpu.RegFile_inst.regs[3],
        u_cpu.RegFile_inst.regs[4],
        u_cpu.RegFile_inst.regs[5],
        u_cpu.RegFile_inst.regs[6],
        u_cpu.RegFile_inst.regs[7],
        u_cpu.RegFile_inst.regs[10],
        u_cpu.DMem_inst.mem[0]
    );
end

// 复位与总仿真时长
initial begin
    rst_ni = 1'b0;
    #20 rst_ni = 1'b1;

    #1000;
    $display("===== Simulation finished =====");
    $finish;
end

// 断言校验
initial begin
    wait(rst_ni == 1'b1);
    @(posedge clk_i);
    @(posedge clk_i);
    forever begin
        @(posedge clk_i);

        if(u_cpu.Current_PC_w == 32'h00000004) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[1] == 32'd10)
                else $error("FAIL: x1 should be 10, addi error");
        end

        if(u_cpu.Current_PC_w == 32'h00000008) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[2] == 32'd20)
                else $error("FAIL: x2 should be 20, addi error");
        end

        if(u_cpu.Current_PC_w == 32'h0000000C) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[3] == 32'd30)
                else $error("FAIL: x3 should be 30, add error");
        end

        if(u_cpu.Current_PC_w == 32'h00000010) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[4] == 32'd10)
                else $error("FAIL: x4 should be 10, sub error");
        end

        if(u_cpu.Current_PC_w == 32'h00000014) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[6] == 32'd30)
                else $error("FAIL: x6 should be 30, or error");
        end

        if(u_cpu.Current_PC_w == 32'h0000001C) begin
            @(negedge clk_i);
            assert(u_cpu.DMem_inst.mem[0] == 32'd30)
                else $error("FAIL: DMem[0] should be 30, sw write error");
        end

        if(u_cpu.Current_PC_w == 32'h00000020) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[7] == 32'd30)
                else $error("FAIL: x7 should be 30, lw read error");
        end

        // 跳转失败检测：以下地址绝对不能执行到
        if(u_cpu.Current_PC_w == 32'h00000024) begin
            $error("FAIL: executed 0x24, beq branch judgement wrong");
        end
        if(u_cpu.Current_PC_w == 32'h0000002C) begin
            $error("FAIL: executed 0x2C, bne branch judgement wrong");
        end
        if(u_cpu.Current_PC_w == 32'h00000034) begin
            $error("FAIL: executed 0x34, jal jump wrong");
        end

        if(u_cpu.Current_PC_w == 32'h00000038) begin
            @(negedge clk_i);
            assert(u_cpu.RegFile_inst.regs[10] == 32'h00000034)
                else $error("FAIL: x10 should be 0x34, jal return address error");
            $display("PASS: reached dead loop at 0x38, all test cases passed");
        end
    end
end

endmodule
