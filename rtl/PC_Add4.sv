module PC_Add4 (
    input  logic [31:0] Current_PC_o,   
    output logic [31:0] PC_plus_4_o     
);

    assign PC_plus_4_o = Current_PC_o + 32'd4;

endmodule
