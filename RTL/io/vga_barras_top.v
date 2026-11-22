// vga_barras_top.v  -  Prueba de VGA en la DE10-Lite
// Muestra 8 barras verticales de color (blanco, amarillo, cian, verde,
// magenta, rojo, azul, negro). Con SW[0] = 1 muestra un borde blanco de
// 1 pixel para comprobar que se ven los 640x480 completos.
// KEY[0] = reset (los botones de la tarjeta son activos en bajo).
module vga_barras_top (
    input  wire       MAX10_CLK1_50,
    input  wire [1:0] KEY,
    input  wire [9:0] SW,
    output reg  [3:0] VGA_R,
    output reg  [3:0] VGA_G,
    output reg  [3:0] VGA_B,
    output reg        VGA_HS,
    output reg        VGA_VS
);

    wire rst = ~KEY[0];

    wire       hs, vs, visible, pix_tick, frame_tick;
    wire [9:0] x, y;

    vga_sync u_sync (
        .clk       (MAX10_CLK1_50),
        .rst       (rst),
        .hs        (hs),
        .vs        (vs),
        .visible   (visible),
        .x         (x),
        .y         (y),
        .pix_tick  (pix_tick),
        .frame_tick(frame_tick)
    );

    // Barra actual: 640 / 8 = 80 pixeles por barra
    reg [2:0] barra;
    always @(*) begin
        if      (x < 10'd80)  barra = 3'd0;
        else if (x < 10'd160) barra = 3'd1;
        else if (x < 10'd240) barra = 3'd2;
        else if (x < 10'd320) barra = 3'd3;
        else if (x < 10'd400) barra = 3'd4;
        else if (x < 10'd480) barra = 3'd5;
        else if (x < 10'd560) barra = 3'd6;
        else                  barra = 3'd7;
    end

    // Color de la barra {R,G,B}, 4 bits por canal
    reg [11:0] color_barra;
    always @(*) begin
        case (barra)
            3'd0: color_barra = 12'hFFF;  // blanco
            3'd1: color_barra = 12'hFF0;  // amarillo
            3'd2: color_barra = 12'h0FF;  // cian
            3'd3: color_barra = 12'h0F0;  // verde
            3'd4: color_barra = 12'hF0F;  // magenta
            3'd5: color_barra = 12'hF00;  // rojo
            3'd6: color_barra = 12'h00F;  // azul
            default: color_barra = 12'h000; // negro
        endcase
    end

    wire es_borde = (x == 10'd0) || (x == 10'd639) || (y == 10'd0) || (y == 10'd479);

    wire [11:0] color = SW[0] ? (es_borde ? 12'hFFF : 12'h000) : color_barra;

    // Se registran juntos color y sincronias para que queden alineados
    always @(posedge MAX10_CLK1_50) begin
        if (rst) begin
            VGA_R  <= 4'h0;
            VGA_G  <= 4'h0;
            VGA_B  <= 4'h0;
            VGA_HS <= 1'b1;
            VGA_VS <= 1'b1;
        end else if (pix_tick) begin
            VGA_HS <= hs;
            VGA_VS <= vs;
            if (visible) begin
                VGA_R <= color[11:8];
                VGA_G <= color[7:4];
                VGA_B <= color[3:0];
            end else begin
                VGA_R <= 4'h0;
                VGA_G <= 4'h0;
                VGA_B <= 4'h0;
            end
        end
    end

endmodule
