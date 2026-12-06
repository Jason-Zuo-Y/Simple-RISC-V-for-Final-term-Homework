`timescale 1ns / 1ps

module tb_Op_CMP;
    logic [31:0] rs1_data_i;
    logic [31:0] rs2_data_i;
    logic        en_CMP_i;
    logic        Zero_o;

    Op_CMP u_Op_CMP (
        .rs1_data_i (rs1_data_i),
        .rs2_data_i (rs2_data_i),
        .en_CMP_i   (en_CMP_i),
        .Zero_o     (Zero_o)
    );

    task automatic check_case (
        input string       case_name,
        input logic [31:0] rs1_value,
        input logic [31:0] rs2_value,
        input logic        enable_value,
        input logic        expected_zero
    );
        begin
            rs1_data_i = rs1_value;
            rs2_data_i = rs2_value;
            en_CMP_i   = enable_value;
            #1;

            if (Zero_o !== expected_zero) begin
                $fatal(1, "%s: expected Zero_o=%0b, got %0b", case_name, expected_zero, Zero_o);
            end

            $display(
                "%0.3f ns | %-20s | en=%0b rs1=%08h rs2=%08h | Zero_o=%0b PASS",
                $realtime / 1ns, case_name, en_CMP_i, rs1_data_i, rs2_data_i, Zero_o
            );
        end
    endtask

    initial begin
        $display("time   | case                 | inputs                     | output");

        // en=0：无论输入是否相等，Zero_o 都必须为 0
        check_case("enable off",     32'h1234_5678, 32'h1234_5678, 1'b0, 1'b0);

        // beq：两个操作数相等时输出 1
        check_case("beq equal",      32'h0000_002A, 32'h0000_002A, 1'b1, 1'b1);

        // beq 不成立：两个操作数不等时输出 0
        check_case("beq unequal",    32'h0000_000A, 32'h0000_0014, 1'b1, 1'b0);

        // bne 不成立：x0 与自身比较时输出 1
        check_case("bne fails",      32'h0000_0000, 32'h0000_0000, 1'b1, 1'b1);

        // 边界值：两个全 1 数据仍应正确比较
        check_case("all ones equal", 32'hFFFF_FFFF, 32'hFFFF_FFFF, 1'b1, 1'b1);

        // 再次关闭使能，确认输出回落到 0
        check_case("enable off again",32'hFFFF_FFFF, 32'hFFFF_FFFF, 1'b0, 1'b0);

        $display("All Op_CMP test cases passed.");
        $finish;
    end
endmodule
