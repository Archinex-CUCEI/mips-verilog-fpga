`timescale 1ns/1ps
// Testbench autoverificable de registro_pc y siguiente_pc.
module tb_pc;
    reg         clk = 1'b0;
    reg         rst = 1'b1;
    reg         en = 1'b1;
    reg         pc_we = 1'b1;

    // siguiente_pc independiente (pruebas combinacionales)
    reg  [31:0] c_pc = 32'd0;
    reg  [15:0] inm16 = 16'd0;
    reg  [25:0] idx = 26'd0;
    reg         es_beq = 1'b0, es_bne = 1'b0, es_j = 1'b0, zero = 1'b0;
    wire [31:0] c_mas4, c_next;

    siguiente_pc u_comb (
        .pc(c_pc), .inm16(inm16), .indice26(idx),
        .es_beq(es_beq), .es_bne(es_bne), .es_j(es_j), .zero(zero),
        .pc_mas4(c_mas4), .pc_next(c_next)
    );

    // PC real conectado a su logica (prueba de sistema)
    wire [31:0] pc, pc_mas4, pc_next;
    wire        falla;
    reg  [15:0] s_inm = 16'd0;
    reg  [25:0] s_idx = 26'd0;
    reg         s_beq = 1'b0, s_bne = 1'b0, s_j = 1'b0, s_zero = 1'b0;

    siguiente_pc u_sig (
        .pc(pc), .inm16(s_inm), .indice26(s_idx),
        .es_beq(s_beq), .es_bne(s_bne), .es_j(s_j), .zero(s_zero),
        .pc_mas4(pc_mas4), .pc_next(pc_next)
    );

    reg [31:0] forzado = 32'd0;
    reg        usar_forzado = 1'b0;
    wire [31:0] entrada_pc = usar_forzado ? forzado : pc_next;

    registro_pc dut (
        .clk(clk), .rst(rst), .en(en), .pc_we(pc_we),
        .pc_next(entrada_pc), .pc(pc), .falla_fetch(falla)
    );

    always #10 clk = ~clk;

    integer errores = 0;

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

    task comb;
        input [31:0] pc_in;
        input [15:0] i16;
        input [25:0] i26;
        input        beq, bne, j, z;
        begin
            c_pc = pc_in; inm16 = i16; idx = i26;
            es_beq = beq; es_bne = bne; es_j = j; zero = z;
            #1;
        end
    endtask

    task paso;   // un flanco de reloj; deja 1 ns para que se estabilicen las salidas
        begin
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        // ---------- Parte 1: logica combinacional ----------
        comb(32'h0, 16'd0, 26'd0, 0, 0, 0, 0);
        check(c_next, 32'h4, "PC + 4 desde 0");

        comb(32'h00000010, 16'd3, 26'd0, 1, 0, 0, 1);
        check(c_next, 32'h00000020, "beq tomado hacia adelante");   // 0x10+4+12

        comb(32'h00000010, 16'd3, 26'd0, 1, 0, 0, 0);
        check(c_next, 32'h00000014, "beq no tomado");

        comb(32'h00000020, 16'hFFFD, 26'd0, 1, 0, 0, 1);
        check(c_next, 32'h00000018, "beq tomado hacia atras (-3)");  // 0x24-12

        comb(32'h00000020, 16'hFFFF, 26'd0, 1, 0, 0, 1);
        check(c_next, 32'h00000020, "beq a si mismo (-1)");          // 0x24-4

        comb(32'h00000010, 16'd0, 26'd0, 1, 0, 0, 1);
        check(c_next, 32'h00000014, "beq con offset 0");

        comb(32'h00000040, 16'd2, 26'd0, 0, 1, 0, 0);
        check(c_next, 32'h0000004C, "bne tomado");                   // 0x44+8

        comb(32'h00000040, 16'd2, 26'd0, 0, 1, 0, 1);
        check(c_next, 32'h00000044, "bne no tomado");

        comb(32'h00000100, 16'd0, 26'h0000010, 0, 0, 1, 0);
        check(c_next, 32'h00000040, "j a indice 0x10");

        comb(32'h0FFFFFFC, 16'd0, 26'd5, 0, 0, 1, 0);
        check(c_next, 32'h10000014, "j usa PC+4[31:28]");

        comb(32'h00000010, 16'd3, 26'd7, 1, 0, 1, 1);
        check(c_next, 32'h0000001C, "j tiene prioridad");

        comb(32'h00000010, 16'd3, 26'd0, 0, 0, 0, 1);
        check(c_next, 32'h00000014, "sin salto aunque zero=1");

        // ---------- Parte 2: registro PC ----------
        repeat (2) @(negedge clk);
        rst = 1'b0;
        check(pc, 32'd0, "PC en reset");

        paso; check(pc, 32'h4, "avanza a 4");
        paso; check(pc, 32'h8, "avanza a 8");
        paso; check(pc, 32'hC, "avanza a C");

        // j al indice 1 (destino 0x4) desde PC = 0xC
        s_j = 1'b1; s_idx = 26'd1;
        paso; check(pc, 32'h4, "salto j a 4");
        s_j = 1'b0;

        // beq tomado desde 0x4 con offset +2 -> 0x4+4+8 = 0x10
        s_beq = 1'b1; s_zero = 1'b1; s_inm = 16'd2;
        paso; check(pc, 32'h10, "beq tomado en el registro");
        s_beq = 1'b0; s_zero = 1'b0;

        // en = 0 congela el PC
        en = 1'b0;
        paso; check(pc, 32'h10, "en=0 congela");
        en = 1'b1;

        // pc_we = 0 congela el PC
        pc_we = 1'b0;
        paso; check(pc, 32'h10, "pc_we=0 congela");
        pc_we = 1'b1;

        // ultimo fetch valido 0x0FFC; luego 0x1000 es invalido
        usar_forzado = 1'b1; forzado = 32'h00000FFC;
        paso; check(pc, 32'h00000FFC, "carga 0x0FFC");
        #1 check({31'd0, falla}, 32'd0, "0x0FFC es valido");
        usar_forzado = 1'b0;
        paso; check(pc, 32'h00001000, "avanza a 0x1000");
        #1 check({31'd0, falla}, 32'd1, "0x1000 es fetch invalido");
        paso; check(pc, 32'h00001000, "PC congelado tras falla");

        // reset limpia la falla
        @(negedge clk) rst = 1'b1;
        @(negedge clk) rst = 1'b0;
        #1 check(pc, 32'd0, "reset tras falla");
        check({31'd0, falla}, 32'd0, "falla limpia tras reset");

        // PC no alineado es invalido
        usar_forzado = 1'b1; forzado = 32'h00000002;
        paso; usar_forzado = 1'b0;
        #1 check({31'd0, falla}, 32'd1, "PC no alineado es invalido");

        if (errores == 0)
            $display("PASA: PC y siguiente PC sin errores");
        else
            $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
