module DE10_Top (
    input        MAX10_CLK1_50,
    input  [3:0] SW,
    output       LEDR0,
    output [6:0] HEX5,
    output [6:0] HEX4,
    output [6:0] HEX3,
    output [6:0] HEX2,
    output [6:0] HEX1,
    output [6:0] HEX0
);

    wire [22:0] instruccion;
    wire [31:0] resultado_alu;
    wire        zf;

    SISTEMA_RARO u_sistema_raro (
        .selector(SW),
        .instruccion(instruccion),
        .DD(resultado_alu),
        .ZF(zf)
    );

    assign LEDR0 = zf;

    // HEX5: valor de los switches en tiempo real
    hex_to_7seg d5 (.val(SW), .hex(HEX5));

    // HEX4: apagado (activo en bajo, 1 = segmento apagado)
    assign HEX4 = 7'b1111111;

    // HEX3..HEX0: resultado de la ALU (bits 15:0)
    hex_to_7seg d3 (.val(resultado_alu[15:12]), .hex(HEX3));
    hex_to_7seg d2 (.val(resultado_alu[11:8]),  .hex(HEX2));
    hex_to_7seg d1 (.val(resultado_alu[7:4]),   .hex(HEX1));
    hex_to_7seg d0 (.val(resultado_alu[3:0]),   .hex(HEX0));

endmodule