// vga_sync.v  -  Sincronia VGA 640x480 @ 60 Hz
// Reloj de entrada: 50 MHz. El "reloj de pixel" de 25 MHz es un pulso de
// habilitacion (pix_tick) cada 2 ciclos, igual que el resto del diseno.
// Polaridad de sincronia: negativa (HS y VS en bajo durante el pulso).
//
//            visible  front  sync  back  total
// Horizontal   640      16     96    48    800  (pixeles)
// Vertical     480      10      2    33    525  (lineas)
module vga_sync (
    input  wire       clk,         // 50 MHz
    input  wire       rst,         // activo en alto
    output wire       hs,          // sincronia horizontal (activa en bajo)
    output wire       vs,          // sincronia vertical   (activa en bajo)
    output wire       visible,     // 1 dentro de los 640x480 visibles
    output wire [9:0] x,           // columna actual 0..799
    output wire [9:0] y,           // linea actual   0..524
    output wire       pix_tick,    // 1 cada 2 ciclos de clk (25 MHz)
    output wire       frame_tick   // 1 ciclo al terminar cada cuadro
);

    localparam H_VIS   = 640;
    localparam H_FRONT = 16;
    localparam H_SYNC  = 96;
    localparam H_TOTAL = 800;

    localparam V_VIS   = 480;
    localparam V_FRONT = 10;
    localparam V_SYNC  = 2;
    localparam V_TOTAL = 525;

    // Habilitacion de pixel: alterna 0,1,0,1...
    reg pix_div;
    always @(posedge clk) begin
        if (rst)
            pix_div <= 1'b0;
        else
            pix_div <= ~pix_div;
    end
    assign pix_tick = pix_div;

    // Contadores de columna y linea
    reg [9:0] hcount;
    reg [9:0] vcount;

    always @(posedge clk) begin
        if (rst) begin
            hcount <= 10'd0;
            vcount <= 10'd0;
        end else if (pix_tick) begin
            if (hcount == H_TOTAL - 1) begin
                hcount <= 10'd0;
                if (vcount == V_TOTAL - 1)
                    vcount <= 10'd0;
                else
                    vcount <= vcount + 10'd1;
            end else begin
                hcount <= hcount + 10'd1;
            end
        end
    end

    assign x = hcount;
    assign y = vcount;

    assign hs = ~((hcount >= H_VIS + H_FRONT) && (hcount < H_VIS + H_FRONT + H_SYNC));
    assign vs = ~((vcount >= V_VIS + V_FRONT) && (vcount < V_VIS + V_FRONT + V_SYNC));

    assign visible = (hcount < H_VIS) && (vcount < V_VIS);

    assign frame_tick = pix_tick && (hcount == H_TOTAL - 1) && (vcount == V_TOTAL - 1);

endmodule
