// siguiente_pc.v  -  Logica combinacional del siguiente PC
//   PC + 4
//   beq: si zero = 1 -> PC + 4 + 4 * signext(inm16)
//   bne: si zero = 0 -> PC + 4 + 4 * signext(inm16)
//   j  : {(PC+4)[31:28], indice26, 2'b00}
// Sin delay slot. zero es la bandera de la ALU al restar rs - rt.
module siguiente_pc (
    input  wire [31:0] pc,
    input  wire [15:0] inm16,      // instr[15:0]
    input  wire [25:0] indice26,   // instr[25:0]
    input  wire        es_beq,
    input  wire        es_bne,
    input  wire        es_j,
    input  wire        zero,
    output wire [31:0] pc_mas4,
    output wire [31:0] pc_next
);

    wire [31:0] inm_ext = {{16{inm16[15]}}, inm16};

    assign pc_mas4 = pc + 32'd4;

    wire [31:0] destino_br = pc_mas4 + (inm_ext << 2);
    wire [31:0] destino_j  = {pc_mas4[31:28], indice26, 2'b00};

    wire tomar_br = (es_beq &  zero) | (es_bne & ~zero);

    assign pc_next = es_j     ? destino_j  :
                     tomar_br ? destino_br :
                                pc_mas4;

endmodule
