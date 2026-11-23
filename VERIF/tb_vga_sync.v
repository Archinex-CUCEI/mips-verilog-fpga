`timescale 1ns/1ps
// Comprueba los tiempos de la sincronia VGA con reloj de 50 MHz:
//   periodo de linea  = 800 px * 40 ns   = 32000 ns
//   pulso HS en bajo  = 96 px  * 40 ns   = 3840 ns
//   periodo de cuadro = 525 lineas       = 16800000 ns
//   pulso VS en bajo  = 2 lineas         = 64000 ns
module tb_vga_sync;
    reg clk = 1'b0;
    reg rst = 1'b1;
    always #10 clk = ~clk;

    wire       hs, vs, visible, pix_tick, frame_tick;
    wire [9:0] x, y;

    vga_sync dut (
        .clk(clk), .rst(rst), .hs(hs), .vs(vs), .visible(visible),
        .x(x), .y(y), .pix_tick(pix_tick), .frame_tick(frame_tick)
    );

    time t_hs_fall = 0, t_hs_rise = 0, t_vs_fall = 0, t_vs_rise = 0;
    integer errores = 0;
    integer lineas  = 0;
    integer cuadros = 0;

    always @(negedge hs) begin
        if (t_hs_fall != 0) begin
            lineas = lineas + 1;
            if (($time - t_hs_fall) != 32000) begin
                errores = errores + 1;
                $display("ERROR periodo de linea: %0t", $time - t_hs_fall);
            end
        end
        t_hs_fall = $time;
    end

    always @(posedge hs) begin
        if (t_hs_fall != 0 && ($time - t_hs_fall) != 3840) begin
            errores = errores + 1;
            $display("ERROR ancho de HS: %0t", $time - t_hs_fall);
        end
    end

    always @(negedge vs) begin
        if (t_vs_fall != 0) begin
            cuadros = cuadros + 1;
            if (($time - t_vs_fall) != 16800000) begin
                errores = errores + 1;
                $display("ERROR periodo de cuadro: %0t", $time - t_vs_fall);
            end
        end
        t_vs_fall = $time;
    end

    always @(posedge vs) begin
        if (t_vs_fall != 0 && ($time - t_vs_fall) != 64000) begin
            errores = errores + 1;
            $display("ERROR ancho de VS: %0t", $time - t_vs_fall);
        end
    end

    initial begin
        #100 rst = 1'b0;
        #40_000_000;   // 40 ms: unos 2 cuadros completos
        if (errores == 0 && cuadros >= 1 && lineas > 1000)
            $display("PASA: %0d lineas y %0d cuadros con tiempos correctos", lineas, cuadros);
        else
            $display("FALLA: %0d errores (lineas=%0d, cuadros=%0d)", errores, lineas, cuadros);
        $finish;
    end
endmodule
