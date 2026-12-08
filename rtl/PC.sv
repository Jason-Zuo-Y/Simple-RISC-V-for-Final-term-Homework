module PC (
    input  logic        clk_i,          
    input  logic        rst_ni,       
    input  logic [31:0] Next_PC_i,      
    output logic [31:0] Current_PC_o    
);

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            Current_PC_o <= 32'h0000_0000; 
        end else begin
            Current_PC_o <= Next_PC_i;    
        end
    end

endmodule
