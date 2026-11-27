// alu.v  -  ALU de 32 bits
// Codigos de operacion (los de las diapositivas del profe):
//   0000 AND    0001 OR    0010 suma    0110 resta    0111 slt (con signo)
// zero = 1 cuando el resultado es 0 (lo usan beq y bne al restar rs - rt).
// add y sub no generan excepcion: el resultado se trunca a 32 bits.
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  op,
    output reg  [31:0] y,
    output wire        zero
);

    always @(*) begin
        case (op)
            4'b0000: y = a & b;
            4'b0001: y = a | b;
            4'b0010: y = a + b;
            4'b0110: y = a - b;
            4'b0111: y = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            default: y = 32'd0;
        endcase
    end

    assign zero = (y == 32'd0);

endmodule
