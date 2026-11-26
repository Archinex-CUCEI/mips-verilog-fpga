// vga_framebuffer.v - Framebuffer 32x32 de 12 bits (RGB 4-4-4) con escalado 20x15 a 640x480
// Puerto A (CPU): escritura sincrona en 0x1000..0x1FFF (addr = 0x1000 + 128*y + 4*x)
// Puerto B (VGA): lectura sincrona segun coordenadas x (0..639), y (0..479)
module vga_framebuffer (
    input  wire        clk,
    input  wire        rst,

    // Puerto de escritura desde el bus de datos del procesador
    input  wire        we,          // habilitacion de escritura en framebuffer
    input  wire [9:0]  wr_idx,      // {y_cell[4:0], x_cell[4:0]} = addr[11:2]
    input  wire [11:0] wr_data,     // {R[3:0], G[3:0], B[3:0]}

    // Puerto de lectura hacia VGA
    input  wire [9:0]  px_x,        // 0..799
    input  wire [9:0]  px_y,        // 0..524
    input  wire        visible,
    input  wire        pix_tick,
    input  wire        border_en,   // 1 = dibuja marco blanco de 1 px en el borde 640x480
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b
);

    // 1024 celdas de 12 bits (32 x 32)
    (* ramstyle = "M9K" *) reg [11:0] vram [0:1023];

    integer i;
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            vram[i] = 12'h000;
    end

    // Escritura desde CPU
    always @(posedge clk) begin
        if (we)
            vram[wr_idx] <= wr_data;
    end

    // Division combinacional exacta entre 20 (x/20) y 15 (y/15) para 0..639 y 0..479
    // x_cell = (px_x * 205) >> 12  (exacto para todo px_x en 0..639)
    // y_cell = (px_y * 273) >> 12  (exacto para todo px_y en 0..479)
    wire [18:0] x_mul  = px_x * 10'd205;
    wire [18:0] y_mul  = px_y * 10'd273;
    wire [4:0]  x_cell = x_mul[16:12];
    wire [4:0]  y_cell = y_mul[16:12];
    wire [9:0]  rd_idx = {y_cell, x_cell};

    // Lectura sincrona de VRAM
    reg [11:0] cell_rgb;
    always @(posedge clk) begin
        cell_rgb <= vram[rd_idx];
    end

    wire es_borde = border_en && ((px_x == 10'd0) || (px_x == 10'd639) ||
                                  (px_y == 10'd0) || (px_y == 10'd479));

    wire [11:0] rgb_out = es_borde ? 12'hFFF : cell_rgb;

    always @(posedge clk) begin
        if (rst) begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;
        end else if (pix_tick) begin
            if (visible) begin
                vga_r <= rgb_out[11:8];
                vga_g <= rgb_out[7:4];
                vga_b <= rgb_out[3:0];
            end else begin
                vga_r <= 4'h0;
                vga_g <= 4'h0;
                vga_b <= 4'h0;
            end
        end
    end

endmodule
