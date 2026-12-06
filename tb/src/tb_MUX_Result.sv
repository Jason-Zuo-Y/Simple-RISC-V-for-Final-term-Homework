// File        : tb_MUX_Result.sv
// Description : Self-checking testbench for MUX_Result.sv

`timescale 1ns / 1ps

module tb_MUX_Result;

    logic [2:0]  Result_Sel_i;
    logic [31:0] add_result_i;
    logic [31:0] sub_result_i;
    logic [31:0] and_result_i;
    logic [31:0] or_result_i;
    logic [31:0] addi_result_i;
    logic [31:0] ReadData_i;
    logic [31:0] PC_plus_4_i;
    logic [31:0] WriteData_o;

    MUX_Result dut (
        .Result_Sel_i     (Result_Sel_i),
        .add_result_i     (add_result_i),
        .sub_result_i     (sub_result_i),
        .and_result_i     (and_result_i),
        .or_result_i      (or_result_i),
        .addi_result_i    (addi_result_i),
        .ReadData_i       (ReadData_i),
        .PC_plus_4_i      (PC_plus_4_i),
        .WriteData_o      (WriteData_o)
    );

    initial begin
        add_result_i  = 32'h0000_0001;
        sub_result_i  = 32'h0000_0002;
        and_result_i  = 32'h0000_0004;
        or_result_i   = 32'h0000_0008;
        addi_result_i = 32'h0000_0010;
        ReadData_i    = 32'h0000_0020;
        PC_plus_4_i   = 32'h0000_0040;

        Result_Sel_i = 3'b000;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0001) $fatal(1, "add path failed");

        Result_Sel_i = 3'b001;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0002) $fatal(1, "sub path failed");

        Result_Sel_i = 3'b010;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0004) $fatal(1, "and path failed");

        Result_Sel_i = 3'b011;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0008) $fatal(1, "or path failed");

        Result_Sel_i = 3'b100;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0010) $fatal(1, "addi path failed");

        Result_Sel_i = 3'b101;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0020) $fatal(1, "ReadData path failed");

        Result_Sel_i = 3'b110;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0040) $fatal(1, "PC_plus_4 path failed");

        Result_Sel_i = 3'b111;
        #10;
        $display("Result_Sel_i=%b, WriteData_o=%h", Result_Sel_i, WriteData_o);
        if (WriteData_o !== 32'h0000_0000) $fatal(1, "default path failed");

        $display("tb_MUX_Result passed.");
        $finish;
    end

endmodule
