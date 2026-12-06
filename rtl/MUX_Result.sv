// File        : MUX_Result.sv
// Module      : MUX_Result
// Language    : SystemVerilog
// Description : Selects the final register write-back result.
//
// result_sel_i encoding, matching Control.Result_Sel_o:
//   000 = add result
//   001 = sub result
//   010 = and result
//   011 = or result
//   100 = addi result
//   101 = memory read data
//   110 = PC + 4
//   default = 0

module MUX_Result (
    input  logic [2:0]  result_sel_i,
    input  logic [31:0] add_result_i,
    input  logic [31:0] sub_result_i,
    input  logic [31:0] and_result_i,
    input  logic [31:0] or_result_i,
    input  logic [31:0] addi_result_i,
    input  logic [31:0] mem_read_data_i,
    input  logic [31:0] pc_plus4_i,
    output logic [31:0] result_o
);

    always_comb begin
        case (result_sel_i)
            3'b000:  result_o = add_result_i;
            3'b001:  result_o = sub_result_i;
            3'b010:  result_o = and_result_i;
            3'b011:  result_o = or_result_i;
            3'b100:  result_o = addi_result_i;
            3'b101:  result_o = mem_read_data_i;
            3'b110:  result_o = pc_plus4_i;
            default: result_o = 32'd0;
        endcase
    end

endmodule
