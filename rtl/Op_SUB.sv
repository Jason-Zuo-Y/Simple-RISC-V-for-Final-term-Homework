// ============================================================
// File        : Op_SUB.sv
// Module      : Op_SUB
// Language    : SystemVerilog
// Description : 32-bit subtractor for RISC-V single-cycle CPU
//               (Core Operation A)
//
// Port naming follows the PC_IF.sv template:
//   input  ports end with _i
//   output ports end with _o
//
//   rs1_data_i  [31:0]  input   first operand
//   rs2_data_i  [31:0]  input   second operand
//   en_SUB_i            input   enable, active HIGH
//   sub_result_o[31:0]  output  subtraction result
//
// Note: 32-bit two's-complement subtraction, purely combinational.
// ============================================================

`timescale 1ns/1ps

module Op_SUB (
    input  logic [31:0] rs1_data_i,
    input  logic [31:0] rs2_data_i,
    input  logic        en_SUB_i,
    output logic [31:0] sub_result_o
);

    // High-active enable. When en_SUB_i is low, force the output to zero.
    assign sub_result_o = en_SUB_i ? (rs1_data_i - rs2_data_i) : 32'd0;

endmodule
