`timescale 1ns/1ps
// Prueba de la envoltura de la tarjeta: botones, switches, displays y LEDs.
module tb_DE10_Top;
    reg        clk = 1'b0;
    reg  [1:0] KEY = 2'b11;       // botones sueltos
    reg  [9:0] SW  = 10'd0;
    wire [9:0] LEDR;
    wire [7:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
    always #10 clk = ~clk;

    DE10_Top #(.ROM_BYTES(4096), .INIT_FILE("prog_main.hex"), .DEB_MAX(4)) dut (
        .MAX10_CLK1_50(clk), .KEY(KEY), .SW(SW), .LEDR(LEDR),
        .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5), .VGA_R(), .VGA_G(), .VGA_B(), .VGA_HS(), .VGA_VS());

    integer errores = 0;

    task check;
        input [31:0] obtenido;
        input [31:0] esperado;
        input [319:0] nombre;
        begin
            if (obtenido !== esperado) begin
                errores = errores + 1;
                $display("ERROR %0s: obtenido=%h esperado=%h", nombre, obtenido, esperado);
            end
        end
    endtask

    task pulsar;   // presiona KEY[1] el tiempo suficiente para el antirrebote y espera
        begin
            KEY[1] = 1'b0; repeat (20) @(posedge clk);
            KEY[1] = 1'b1; repeat (40) @(posedge clk);
        end
    endtask

    function [31:0] reg_t0; input dummy; reg_t0 = dut.u_mips.u_rf.regs[8]; endfunction

    initial begin
        // Reset con KEY[0]
        KEY[0] = 1'b0; repeat (6) @(posedge clk);
        KEY[0] = 1'b1; repeat (10) @(posedge clk);
        check({28'd0, dut.state}, 32'd0, "tras reset: estado FETCH");
        check(dut.dbg_pc, 32'd0, "tras reset: PC = 0");

        // ---- Paso por etapa (SW[1]=0): un pulso = un estado ----
        SW[0] = 1'b0; SW[1] = 1'b0;
        pulsar; check({28'd0, dut.state}, 32'd1, "etapa 1: DEC");
        check(dut.dbg_pc, 32'd4, "etapa 1: PC ya avanzo a 4");
        check(dut.dbg_ir, 32'h2408000A, "etapa 1: IR = addi $t0,$zero,10");
        pulsar; check({28'd0, dut.state}, 32'd4, "etapa 2: EXI");
        pulsar; check({28'd0, dut.state}, 32'd5, "etapa 3: WBI");
        check(reg_t0(0), 32'd0, "WBI aun no escribio");
        pulsar; check({28'd0, dut.state}, 32'd0, "etapa 4: vuelve a FETCH");
        check(reg_t0(0), 32'd10, "$t0 = 10 tras la instruccion");

        // ---- Paso por instruccion (SW[1]=1): un pulso = una instruccion ----
        SW[1] = 1'b1;
        pulsar;
        check({28'd0, dut.state}, 32'd0, "una instruccion completa: de vuelta en FETCH");
        check(dut.dbg_pc, 32'd8, "PC = 8 tras la 2a instruccion");
        check(dut.u_mips.u_rf.regs[9], 32'd3, "$t1 = 3");
        pulsar;                                   // add $t2,$t0,$t1
        check(dut.u_mips.u_rf.regs[10], 32'd13, "$t2 = 13");
        check({31'd0, LEDR[4]}, 32'd0, "LEDR[4] apagado al terminar");

        // ---- El pulso no hace nada con KEY[1] suelto ----
        repeat (50) @(posedge clk);
        check(dut.dbg_pc, 32'd12, "sin pulsar no avanza");

        // ---- Displays: PC en HEX3..HEX0 ----
        SW[9:8] = 2'b00; #1;
        check({24'd0, HEX0}, {24'd0, 1'b1, 7'b1000110}, "HEX0 muestra C (PC=0x000C)");

        // ---- Modo continuo a 50 MHz (SW[3:2]=11) ----
        KEY[0] = 1'b0; repeat (6) @(posedge clk); KEY[0] = 1'b1; repeat (4) @(posedge clk);
        SW[0] = 1'b1; SW[3:2] = 2'b11;
        repeat (1500) @(posedge clk);
        check({31'd0, LEDR[9]}, 32'd0, "continuo: sin HALT");
        check(dut.u_mips.u_rf.regs[21], 32'd1, "continuo: marca de exito $s5 = 1");
        check({31'd0, LEDR[6]}, 32'd1, "LEDR[6] = modo continuo");
        check(dut.dbg_pc_ir, 32'h70, "continuo: en el salto final");

        // ---- Velocidad lenta: el tick no es continuo ----
        SW[3:2] = 2'b10;   // 16 Hz
        KEY[0] = 1'b0; repeat (6) @(posedge clk); KEY[0] = 1'b1; repeat (4) @(posedge clk);
        repeat (200) @(posedge clk);   // mucho menos de 1 tick a 16 Hz (3,125,000 ciclos)
        check(dut.dbg_pc, 32'd0, "16 Hz: aun no avanza en 200 ciclos");

        if (errores == 0) $display("PASA: DE10_Top sin errores");
        else              $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
