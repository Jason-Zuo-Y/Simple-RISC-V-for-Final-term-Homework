`timescale 1ns/1ps

module PC_Add4 (
    input  logic [31:0] Current_PC_i,   
    output logic [31:0] PC_plus_4_o     
);

    assign PC_plus_4_o = Current_PC_i + 32'd4;

endmodule
