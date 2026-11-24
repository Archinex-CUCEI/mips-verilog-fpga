`timescale 1ns/1ps
// Testbench autoverificable del banco de registros.
module tb_banco_registros;
    reg         clk = 1'b0;
    reg         rst = 1'b1;
    reg         en  = 1'b1;
    reg         we  = 1'b0;
    reg  [4:0]  ra1 = 5'd0, ra2 = 5'd0, wa = 5'd0, dbg_addr = 5'd0;
    reg  [31:0] wd  = 32'd0;
    wire [31:0] rd1, rd2, dbg_data;

    banco_registros dut (
        .clk(clk), .rst(rst), .en(en), .we(we),
        .ra1(ra1), .ra2(ra2), .wa(wa), .wd(wd),
        .rd1(rd1), .rd2(rd2), .dbg_addr(dbg_addr), .dbg_data(dbg_data)
    );

    always #10 clk = ~clk;

    integer errores = 0;
    integer k;

    task check;
        input [31:0] obtenido;
        input [31:0] esperado;
        input [255:0] nombre;
        begin
            if (obtenido !== esperado) begin
                errores = errores + 1;
                $display("ERROR %0s: obtenido=%h esperado=%h", nombre, obtenido, esperado);
            end
        end
    endtask

    // Escribe un registro (un ciclo de reloj)
    task escribir;
        input [4:0]  r;
        input [31:0] v;
        begin
            @(negedge clk);
            wa = r; wd = v; we = 1'b1;
            @(negedge clk);
            we = 1'b0;
        end
    endtask

    initial begin
        // 1. Reset: todos los registros en 0
        repeat (2) @(negedge clk);
        rst = 1'b0;
        for (k = 0; k < 32; k = k + 1) begin
            ra1 = k[4:0];
            #1 check(rd1, 32'd0, "reset a cero");
        end

        // 2. Escribir y leer por los dos puertos a la vez
        escribir(5'd8,  32'h0000000A);   // $t0 = 10
        escribir(5'd9,  32'h00000003);   // $t1 = 3
        ra1 = 5'd8; ra2 = 5'd9;
        #1 check(rd1, 32'h0000000A, "lectura puerto 1");
        check(rd2, 32'h00000003, "lectura puerto 2");

        // 3. Leer el mismo registro por los dos puertos
        ra1 = 5'd8; ra2 = 5'd8;
        #1 check(rd1, 32'h0000000A, "mismo reg puerto 1");
        check(rd2, 32'h0000000A, "mismo reg puerto 2");

        // 4. $zero no se puede escribir
        escribir(5'd0, 32'hFFFFFFFF);
        ra1 = 5'd0;
        #1 check(rd1, 32'd0, "$zero sigue en 0");
        dbg_addr = 5'd0;
        #1 check(dbg_data, 32'd0, "$zero en depuracion");

        // 5. Sin we no se escribe
        @(negedge clk);
        wa = 5'd10; wd = 32'hDEADBEEF; we = 1'b0;
        @(negedge clk);
        ra1 = 5'd10;
        #1 check(rd1, 32'd0, "sin we no escribe");

        // 6. Sin en no se escribe
        @(negedge clk);
        en = 1'b0; wa = 5'd10; wd = 32'hDEADBEEF; we = 1'b1;
        @(negedge clk);
        we = 1'b0; en = 1'b1;
        ra1 = 5'd10;
        #1 check(rd1, 32'd0, "sin en no escribe");

        // 7. Los 31 registros guardan valores distintos sin pisarse
        for (k = 1; k < 32; k = k + 1)
            escribir(k[4:0], 32'hA5000000 + k);
        for (k = 1; k < 32; k = k + 1) begin
            ra1 = k[4:0]; dbg_addr = k[4:0];
            #1 check(rd1, 32'hA5000000 + k, "valor por registro");
            check(dbg_data, 32'hA5000000 + k, "puerto de depuracion");
        end

        // 8. Valores extremos
        escribir(5'd20, 32'hFFFFFFFF);
        escribir(5'd21, 32'h80000000);
        ra1 = 5'd20; ra2 = 5'd21;
        #1 check(rd1, 32'hFFFFFFFF, "todo unos");
        check(rd2, 32'h80000000, "bit mas significativo");

        // 9. Reset otra vez deja todo en 0
        @(negedge clk) rst = 1'b1;
        @(negedge clk) rst = 1'b0;
        for (k = 0; k < 32; k = k + 1) begin
            ra1 = k[4:0];
            #1 check(rd1, 32'd0, "segundo reset");
        end

        if (errores == 0)
            $display("PASA: banco de registros sin errores");
        else
            $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
