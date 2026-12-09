`timescale 1ns/1ps

module PC (
    input  logic        clk_i,          
    input  logic        rst_ni,       
    input  logic [31:0] Next_PC_i,      
    output logic [31:0] Current_PC_o    
);

    logic rst_n_sync1;
    logic rst_n_sync2;

    always_ff @(posedge clk_i or negedge rst_ni) begin
        if(!rst_ni) begin
            rst_n_sync1 <= 1'b0;
            rst_n_sync2 <= 1'b0;
        end else begin
            rst_n_sync1 <= rst_ni;
            rst_n_sync2 <= rst_n_sync1;
        end
    end

    always_ff @(posedge clk_i or negedge rst_n_sync2) begin
        if (!rst_n_sync2) begin
            Current_PC_o <= 32'h0000_0000; 
        end else begin
            Current_PC_o <= Next_PC_i;
        end
    end

endmodule
