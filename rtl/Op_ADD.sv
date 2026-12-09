// ============================================================
// File        : Op_ADD.sv
// Module      : Op_ADD
// Language    : SystemVerilog
// Description : 32-bit adder for RISC-V single-cycle CPU
//               (Core Operation A)
//
// Port naming follows the PC_IF.sv template:
//   input  ports end with _i
//   output ports end with _o
//
//   rs1_data_i  [31:0]  input   first operand
//   rs2_data_i  [31:0]  input   second operand
//   en_ADD_i            input   enable, active HIGH
//   add_result_o[31:0]  output  addition result
//
// Note: purely combinational, no clock, no latch.
// ============================================================

`timescale 1ns/1ps

module Op_ADD (
    input  logic [31:0] rs1_data_i,
    input  logic [31:0] rs2_data_i,
    input  logic        en_ADD_i,
    output logic [31:0] add_result_o
);

    // High-active enable. When en_ADD_i is low, force the output to zero.
    assign add_result_o = en_ADD_i ? (rs1_data_i + rs2_data_i) : 32'd0;

endmodule
