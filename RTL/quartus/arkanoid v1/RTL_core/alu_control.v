// ALU Control: ALUOp (2b) + funct -> ALUControl (4b)
// ALUOp: 00 suma | 01 resta | 10 segun funct | 11 OR (ori, reservado para tipo I)
module alu_control (
    input      [1:0] ALUOp,
    input      [5:0] funct,
    output reg [3:0] ALUControl,
    output reg       illegal      // 1 = funct no soportado con ALUOp=10
);
    always @(*) begin
        illegal    = 1'b0;
        ALUControl = 4'b0010;
        case (ALUOp)
            2'b00: ALUControl = 4'b0010;           // ADD
            2'b01: ALUControl = 4'b0110;           // SUB
            2'b11: ALUControl = 4'b0001;           // OR
            2'b10: begin
                case (funct)
                    6'h21: ALUControl = 4'b0010;   // add
                    6'h23: ALUControl = 4'b0110;   // sub
                    6'h24: ALUControl = 4'b0000;   // and
                    6'h25: ALUControl = 4'b0001;   // or
                    6'h2A: ALUControl = 4'b0111;   // slt
                    default: begin
                        ALUControl = 4'b0010;
                        illegal    = 1'b1;
                    end
                endcase
            end
        endcase
    end
endmodule
