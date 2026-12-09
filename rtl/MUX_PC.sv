// File        : MUX_PC.sv
// Module      : MUX_PC
// Language    : SystemVerilog
// Description : Selects the next PC value.
//
// PCSrc_i encoding, matching Control.PCSrc_o:
//   0 = PC + 4
//   1 = branch / jump target

`timescale 1ns/1ps

module MUX_PC (
    input  logic        PCSrc_i,
    input  logic [31:0] PC_plus_4_i,
    input  logic [31:0] Target_PC_i,
    output logic [31:0] Next_PC_o
);

    always_comb begin
        case (PCSrc_i)
            1'b0:    Next_PC_o = PC_plus_4_i;
            1'b1:    Next_PC_o = Target_PC_i;
            default: Next_PC_o = PC_plus_4_i;
        endcase
    end

endmodule
