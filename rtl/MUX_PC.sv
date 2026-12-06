// File        : MUX_PC.sv
// Module      : MUX_PC
// Language    : SystemVerilog
// Description : Selects the next PC value.
//
// pc_src_i encoding, matching Control.PCSrc_o:
//   0 = PC + 4
//   1 = branch / jump target

module MUX_PC (
    input  logic        pc_src_i,
    input  logic [31:0] pc_plus4_i,
    input  logic [31:0] pc_target_i,
    output logic [31:0] next_pc_o
);

    always_comb begin
        case (pc_src_i)
            1'b0:    next_pc_o = pc_plus4_i;
            1'b1:    next_pc_o = pc_target_i;
            default: next_pc_o = pc_plus4_i;
        endcase
    end

endmodule
