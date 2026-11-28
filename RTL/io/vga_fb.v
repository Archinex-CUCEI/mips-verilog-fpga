// vga_fb.v  -  Salida VGA 640x480 que muestra el framebuffer de 32 x 32 celdas
// Cada celda mide 20 x 15 pixeles. Usa vga_sync (pixel de 25 MHz por habilitacion).
module vga_fb (
    input  wire        clk,         // 50 MHz
    input  wire        rst,
    output wire [9:0]  fb_addr,     // celda actual: y*32 + x
    input  wire [11:0] fb_data,     // color de esa celda (lectura sincrona, 1 ciclo)
    output reg  [3:0]  VGA_R,
    output reg  [3:0]  VGA_G,
    output reg  [3:0]  VGA_B,
    output reg         VGA_HS,
    output reg         VGA_VS,
    output wire        frame_tick   // 1 ciclo por cuadro
);
    wire       hs, vs, visible, pix_tick;
    wire [9:0] x, y;

    vga_sync u_sync (
        .clk(clk), .rst(rst), .hs(hs), .vs(vs), .visible(visible),
        .x(x), .y(y), .pix_tick(pix_tick), .frame_tick(frame_tick)
    );

    wire [9:0] cx = x / 10'd20;
    wire [9:0] cy = y / 10'd15;
    assign fb_addr = {cy[4:0], cx[4:0]};

    // La direccion cambia en un pix_tick; la RAM entrega el dato un ciclo despues
    // y el siguiente pix_tick lo captura junto con las sincronias de ese pixel.
    always @(posedge clk) begin
        if (rst) begin
            VGA_R <= 4'h0; VGA_G <= 4'h0; VGA_B <= 4'h0;
            VGA_HS <= 1'b1; VGA_VS <= 1'b1;
        end else if (pix_tick) begin
            VGA_HS <= hs;
            VGA_VS <= vs;
            if (visible) begin
                VGA_R <= fb_data[11:8];
                VGA_G <= fb_data[7:4];
                VGA_B <= fb_data[3:0];
            end else begin
                VGA_R <= 4'h0; VGA_G <= 4'h0; VGA_B <= 4'h0;
            end
        end
    end
endmodule
