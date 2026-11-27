// extension.v  -  Extension del inmediato de 16 bits a 32 bits
//   ext_cero = 0: extension con signo  (addi, lw, sw, beq, bne)
//   ext_cero = 1: extension con ceros  (ori)
module extension (
    input  wire [15:0] in,
    input  wire        ext_cero,
    output wire [31:0] y
);

    assign y = ext_cero ? {16'd0, in} : {{16{in[15]}}, in};

endmodule
