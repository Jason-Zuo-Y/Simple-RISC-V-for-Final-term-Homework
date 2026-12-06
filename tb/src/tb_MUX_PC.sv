// File        : tb_MUX_PC.sv
// Description : Self-checking testbench for MUX_PC.sv

`timescale 1ns / 1ps

module tb_MUX_PC;

    logic        PCSrc_i;
    logic [31:0] PC_plus_4_i;
    logic [31:0] Target_PC_i;
    logic [31:0] Next_PC_o;

    MUX_PC dut (
        .PCSrc_i     (PCSrc_i),
        .PC_plus_4_i (PC_plus_4_i),
        .Target_PC_i (Target_PC_i),
        .Next_PC_o   (Next_PC_o)
    );

    initial begin
        PC_plus_4_i = 32'h0000_0100;
        Target_PC_i = 32'h0000_0200;

        PCSrc_i = 1'b0;
        #10;
        $display("PCSrc_i=%b, Next_PC_o=%h", PCSrc_i, Next_PC_o);
        if (Next_PC_o !== 32'h0000_0100) $fatal(1, "PC_plus_4 path failed");

        PCSrc_i = 1'b1;
        #10;
        $display("PCSrc_i=%b, Next_PC_o=%h", PCSrc_i, Next_PC_o);
        if (Next_PC_o !== 32'h0000_0200) $fatal(1, "Target_PC path failed");

        PCSrc_i = 1'bx;
        #10;
        $display("PCSrc_i=%b, Next_PC_o=%h", PCSrc_i, Next_PC_o);
        if (Next_PC_o !== 32'h0000_0100) $fatal(1, "Default path failed");

        $display("tb_MUX_PC passed.");
        $finish;
    end

endmodule
