module PC (
    input  logic        clk,          
    input  logic        rst_n,       
    input  logic [31:0] Next_PC,      
    output logic [31:0] Current_PC    
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            Current_PC <= 32'h0000_0000; 
        end else begin
            Current_PC <= Next_PC;    
        end
    end

endmodule
