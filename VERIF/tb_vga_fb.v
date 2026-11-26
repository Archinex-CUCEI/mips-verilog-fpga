`timescale 1ns/1ps
module tb_vga_fb;
    reg clk = 1'b0;
    reg rst = 1'b1;
    always #10 clk = ~clk; // 50 MHz

    reg        we      = 1'b0;
    reg [9:0]  wr_idx  = 10'd0;
    reg [11:0] wr_data = 12'd0;

    wire       hs, vs, visible, pix_tick, frame_tick;
    wire [9:0] vx, vy;
    wire [3:0] r, g, b;

    vga_sync u_sync (
        .clk(clk), .rst(rst), .hs(hs), .vs(vs), .visible(visible),
        .x(vx), .y(vy), .pix_tick(pix_tick), .frame_tick(frame_tick)
    );

    vga_framebuffer dut (
        .clk(clk), .rst(rst),
        .we(we), .wr_idx(wr_idx), .wr_data(wr_data),
        .px_x(vx), .px_y(vy), .visible(visible),
        .pix_tick(pix_tick), .border_en(1'b0),
        .vga_r(r), .vga_g(g), .vga_b(b)
    );

    integer errores = 0;

    task escribir_celda(input [4:0] cx, input [4:0] cy, input [11:0] color);
        begin
            @(negedge clk);
            we      = 1'b1;
            wr_idx  = {cy, cx};
            wr_data = color;
            @(posedge clk);
            #1 we   = 1'b0;
        end
    endtask

    initial begin
        #100 rst = 1'b0;

        // Ladrillo rojo en (2, 2) -> pixeles x=40..59, y=30..44
        escribir_celda(5'd2, 5'd2, 12'hF00);
        // Bola blanca en (16, 20) -> pixeles x=320..339, y=300..314
        escribir_celda(5'd16, 5'd20, 12'hFFF);
        // Pala verde en (13, 30) -> pixeles x=260..279, y=450..464
        escribir_celda(5'd13, 5'd30, 12'h0F0);
        // Punto azul en (4, 31) -> pixeles x=80..99, y=465..479
        escribir_celda(5'd4, 5'd31, 12'h00F);

        // Recorre un cuadro completo y verifica los centros de cada celda
        wait (frame_tick);
        @(posedge clk);
        while (!frame_tick) begin
            @(posedge clk);
            if (pix_tick && visible) begin
                if (vx == 10'd50 && vy == 10'd37 && {r,g,b} !== 12'hF00) begin
                    $display("ERROR ladrillo (2,2): esperado F00, obtenido %h", {r,g,b});
                    errores = errores + 1;
                end
                if (vx == 10'd330 && vy == 10'd307 && {r,g,b} !== 12'hFFF) begin
                    $display("ERROR bola (16,20): esperado FFF, obtenido %h", {r,g,b});
                    errores = errores + 1;
                end
                if (vx == 10'd270 && vy == 10'd457 && {r,g,b} !== 12'h0F0) begin
                    $display("ERROR pala (13,30): esperado 0F0, obtenido %h", {r,g,b});
                    errores = errores + 1;
                end
                if (vx == 10'd90 && vy == 10'd472 && {r,g,b} !== 12'h00F) begin
                    $display("ERROR punto (4,31): esperado 00F, obtenido %h", {r,g,b});
                    errores = errores + 1;
                end
            end else if (pix_tick && !visible && {r,g,b} !== 12'h000) begin
                $display("ERROR color no negro fuera de zona visible");
                errores = errores + 1;
            end
        end

        if (errores == 0)
            $display("PASA: framebuffer 32x32 escalado a 640x480 verificado.");
        else
            $display("FALLA: %0d errores detectados.", errores);
        $finish;
    end
endmodule
