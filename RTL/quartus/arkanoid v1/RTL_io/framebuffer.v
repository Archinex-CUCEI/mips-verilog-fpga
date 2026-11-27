// framebuffer.v  -  Cuadricula de 32 x 32 celdas, 12 bits por celda (RGB 4-4-4)
// Puerto A: el procesador (lectura y escritura por celda, con en).
// Puerto B: el VGA (solo lectura, lectura sincrona).
// La celda (x, y) esta en la direccion y*32 + x.
module framebuffer (
    input  wire        clk,
    // puerto A (procesador)
    input  wire        en,
    input  wire [9:0]  a_addr,
    input  wire        a_we,
    input  wire        a_re,
    input  wire [11:0] a_wdata,
    output reg  [11:0] a_rdata,
    // puerto B (VGA)
    input  wire [9:0]  b_addr,
    output reg  [11:0] b_rdata
);
    reg [11:0] mem [0:1023];

    integer i;
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            mem[i] = 12'd0;
        a_rdata = 12'd0;
        b_rdata = 12'd0;
    end

    always @(posedge clk) begin
        if (en) begin
            if (a_we) mem[a_addr] <= a_wdata;
            if (a_re) a_rdata <= mem[a_addr];
        end
    end

    always @(posedge clk) begin
        b_rdata <= mem[b_addr];
    end
endmodule
