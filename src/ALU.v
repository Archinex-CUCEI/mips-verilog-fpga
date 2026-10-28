module ALU (
    input [3:0] ALUct1,
    input [31:0] a,
    input [31:0] b,
    output reg [31:0] ALUout,
    output zero
);
    assign zero = (ALUout == 32'd0);
    
    always @(*) begin
        case (ALUct1)

            0:  ALUout = a & b;
            1:  ALUout = a | b;
            2:  ALUout = a + b;
            6:  ALUout = a - b;
            7:  ALUout = (a < b) ? 32'd1 : 32'd0;
            12: ALUout = ~(a | b);

            default: ALUout = 32'd0; 
        endcase
    end
endmodule
