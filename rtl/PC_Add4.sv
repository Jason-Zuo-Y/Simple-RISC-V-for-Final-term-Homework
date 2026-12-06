module PC_Add4 (
    input  logic [31:0] Current_PC,   
    output logic [31:0] PC_plus_4     
);

    assign PC_plus_4 = Current_PC + 32'd4;

endmodule
