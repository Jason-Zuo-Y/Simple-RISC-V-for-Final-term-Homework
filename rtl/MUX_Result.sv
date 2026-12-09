// File        : MUX_Result.sv
// Module      : MUX_Result
// Language    : SystemVerilog
// Description : Selects the final register write-back result.
//
// Result_Sel_i encoding, matching Control.Result_Sel_o:
//   000 = add result
//   001 = sub result
//   010 = and result
//   011 = or result
//   100 = addi result
//   101 = memory read data
//   110 = PC + 4
//   default = 0

`timescale 1ns/1ps

module MUX_Result (
    input  logic [2:0]  Result_Sel_i,
    input  logic [31:0] add_result_i,
    input  logic [31:0] sub_result_i,
    input  logic [31:0] and_result_i,
    input  logic [31:0] or_result_i,
    input  logic [31:0] addi_result_i,
    input  logic [31:0] ReadData_i,
    input  logic [31:0] PC_plus_4_i,
    output logic [31:0] WriteData_o
);

    always_comb begin
        case (Result_Sel_i)
            3'b000:  WriteData_o = add_result_i;
            3'b001:  WriteData_o = sub_result_i;
            3'b010:  WriteData_o = and_result_i;
            3'b011:  WriteData_o = or_result_i;
            3'b100:  WriteData_o = addi_result_i;
            3'b101:  WriteData_o = ReadData_i;
            3'b110:  WriteData_o = PC_plus_4_i;
            default: WriteData_o = 32'd0;
        endcase
    end

endmodule
