`timescale 1ns/1ps
// Testbench autoverificable de la memoria de instrucciones (byte, big-endian).
module tb_memoria_instrucciones;
    reg  [31:0] dir = 32'd0;
    wire [31:0] instr;
    wire [7:0]  b0, b1, b2, b3;

    memoria_instrucciones #(.MEM_BYTES(4096), .ARCHIVO("tb_programa.hex")) dut (
        .dir(dir), .instr(instr), .byte0(b0), .byte1(b1), .byte2(b2), .byte3(b3)
    );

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

    initial begin
        dir = 32'h0000; #1;
        check(instr, 32'h01095021, "palabra en 0x0000");
        check({b0, b1, b2, b3}, 32'h01095021, "bytes en 0x0000");
        check({24'd0, b0}, 32'h01, "byte mas significativo = mem[0]");
        check({24'd0, b3}, 32'h21, "byte menos significativo = mem[3]");

        dir = 32'h0004; #1; check(instr, 32'h01095823, "palabra en 0x0004");
        dir = 32'h0008; #1; check(instr, 32'h8C080004, "palabra en 0x0008");
        dir = 32'h000C; #1; check(instr, 32'h08000000, "palabra en 0x000C");

        dir = 32'h0010; #1; check(instr, 32'h00000000, "bytes no cargados valen 0");
        dir = 32'h0800; #1; check(instr, 32'h00000000, "mitad de memoria sin cargar");

        dir = 32'h0FFC; #1; check(instr, 32'hDEADBEEF, "ultima palabra 0x0FFC");

        dir = 32'h1000; #1; check(instr, 32'h00000000, "fuera de rango 0x1000");
        dir = 32'h0001; #1; check(instr, 32'h00000000, "no alineada 0x0001");
        dir = 32'h0006; #1; check(instr, 32'h00000000, "no alineada 0x0006");
        dir = 32'h80000000; #1; check(instr, 32'h00000000, "direccion muy alta");

        // Vuelve a leer una valida despues de las invalidas
        dir = 32'h0000; #1; check(instr, 32'h01095021, "lectura valida tras invalidas");

        if (errores == 0)
            $display("PASA: memoria de instrucciones sin errores");
        else
            $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
