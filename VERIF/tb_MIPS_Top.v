`timescale 1ns/1ps
// Testbench del MIPS multiciclo: programa con las 12 instrucciones, prueba con
// velocidad lenta (en cada 3 ciclos) y pruebas de fallas (todas deben detener
// el procesador sin escribir).
module tb_MIPS_Top;
    reg clk = 1'b0;
    reg rst = 1'b1;
    always #10 clk = ~clk;

    // en rapido (siempre 1) y en lento (1 de cada 3 ciclos)
    reg [1:0] cnt = 2'd0;
    always @(posedge clk) cnt <= (cnt == 2'd2) ? 2'd0 : cnt + 2'd1;
    wire en_rapido = 1'b1;
    wire en_lento  = (cnt == 2'd0);

    reg [4:0] sel = 5'd0;
    reg [9:0]  sw_tb   = 10'h2A5;
    reg [1:0]  key_tb  = 2'b01;
    reg [15:0] cuad_tb = 16'h1234;

    // ---- instancia principal: programa completo, en rapido ----
    wire [31:0] pc_m, pci_m, ir_m, rg_m; wire [3:0] st_m; wire h_m;
    wire [2:0]  fc_m;     // codigo de falla del programa principal
    MIPS_Top #(.INIT_FILE("prog_main.hex")) u_main (
        .clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(pc_m), .dbg_pc_ir(pci_m), .dbg_ir(ir_m), .dbg_state(st_m),
        .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_m), .fault_code(fc_m), .halt(h_m), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());

    // ---- mismo programa con en lento ----
    wire [31:0] pc_s, pci_s, rg_s; wire h_s;
    MIPS_Top #(.INIT_FILE("prog_main.hex")) u_slow (
        .clk(clk), .rst(rst), .en(en_lento),
        .dbg_pc(pc_s), .dbg_pc_ir(pci_s), .dbg_ir(), .dbg_state(),
        .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_s), .fault_code(), .halt(h_s), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());

    // ---- fallas ----
    wire [31:0] rg_f1, rg_f2, rg_f3, rg_f4, rg_f5; wire h_f1, h_f2, h_f3, h_f4, h_f5;
    wire [3:0]  st_f1;
    wire [2:0]  fc_f1, fc_f2, fc_f3, fc_f4, fc_f5, fc_f6;
    wire [31:0] rg_f6; wire h_f6;
    MIPS_Top #(.INIT_FILE("f1.hex")) u_f1 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(st_f1), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f1), .fault_code(fc_f1), .halt(h_f1), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // lw fuera de rango
    MIPS_Top #(.INIT_FILE("f2.hex")) u_f2 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f2), .fault_code(fc_f2), .halt(h_f2), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // lw no alineado
    MIPS_Top #(.INIT_FILE("f3.hex")) u_f3 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f3), .fault_code(fc_f3), .halt(h_f3), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // opcode desconocido
    MIPS_Top #(.INIT_FILE("f4.hex")) u_f4 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f4), .fault_code(fc_f4), .halt(h_f4), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // sw fuera de rango
    MIPS_Top #(.INIT_FILE("f5.hex"), .ROM_BYTES(8)) u_f5 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f5), .fault_code(fc_f5), .halt(h_f5), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // PC sale de la ROM

    MIPS_Top #(.INIT_FILE("f6.hex")) u_f6 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f6), .fault_code(fc_f6), .halt(h_f6), .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());   // funct ilegal (memoria vacia)

    wire [31:0] rg_f7, rg_f8, rg_io; wire h_f7, h_f8, h_io; wire [2:0] fc_f7, fc_f8;
    wire [23:0] hex_io;
    MIPS_Top #(.INIT_FILE("f7.hex")) u_f7 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f7), .fault_code(fc_f7), .halt(h_f7),
        .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());  // sw a SW (solo lectura)
    MIPS_Top #(.INIT_FILE("f8.hex")) u_f8 (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_f8), .fault_code(fc_f8), .halt(h_f8),
        .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(), .fb_addr(10'd0), .fb_data());  // lw de 0x4000 (sin registro)
    MIPS_Top #(.INIT_FILE("prog_io.hex")) u_io (.clk(clk), .rst(rst), .en(en_rapido),
        .dbg_pc(), .dbg_pc_ir(), .dbg_ir(), .dbg_state(), .dbg_A(), .dbg_B(), .dbg_aluout(), .dbg_mdr(),
        .dbg_reg_addr(sel), .dbg_reg_data(rg_io), .fault_code(), .halt(h_io),
        .sw_in(sw_tb), .key_in(key_tb), .cuadros_in(cuad_tb), .hex_reg(hex_io), .fb_addr(10'd1023), .fb_data(fb_io));
    wire [11:0] fb_io;

    integer errores = 0;
    integer k;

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

    // lee un registro de las instancias y compara
    task reg_ok;
        input [4:0]  r;
        input [31:0] esperado;
        input [319:0] nombre;
        begin
            sel = r; #1;
            check(rg_m, esperado, nombre);
            check(rg_s, esperado, {nombre, " (en lento)"} );
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst = 1'b0;

        // Programa completo: 1000 ciclos rapidos (~ 3000 en la instancia lenta)
        repeat (3100) @(negedge clk);

        check({31'd0, h_m}, 32'd0, "programa principal no se detiene");
        check({29'd0, fc_m}, 32'd0, "programa principal sin codigo de falla");
        check({31'd0, h_s}, 32'd0, "programa lento no se detiene");
        check(pci_m, 32'h70, "instruccion actual = salto final");
        check(pci_s, 32'h70, "instruccion actual lenta = salto final");
        check({28'd0, st_m} < 4'd12 ? 32'd1 : 32'd0, 32'd1, "estado valido");

        reg_ok(5'd8,  32'd10,         "$t0 = 10");
        reg_ok(5'd9,  32'd3,          "$t1 = 3");
        reg_ok(5'd10, 32'd13,         "add");
        reg_ok(5'd11, 32'd7,          "sub");
        reg_ok(5'd12, 32'd2,          "and");
        reg_ok(5'd13, 32'd11,         "or");
        reg_ok(5'd14, 32'd1,          "slt 3<10");
        reg_ok(5'd15, 32'd0,          "slt 10<3");
        reg_ok(5'd16, 32'h0000FFFF,   "ori extension con ceros");
        reg_ok(5'd17, 32'hFFFFFFFF,   "addi extension con signo");
        reg_ok(5'd18, 32'd13,         "lw palabra 0");
        reg_ok(5'd19, 32'd7,          "lw palabra 4");
        reg_ok(5'd20, 32'd0,          "saltos beq/bne: addi omitidos");
        reg_ok(5'd4,  32'd5,          "ciclo cuenta 5");
        reg_ok(5'd5,  32'd5,          "limite del ciclo");
        reg_ok(5'd21, 32'd1,          "marca de exito");
        reg_ok(5'd0,  32'd0,          "$zero");

        // Fallas: todas se detienen y no ejecutan lo que sigue
        check({31'd0, h_f1}, 32'd1, "lw fuera de rango detiene");
        check({31'd0, h_f2}, 32'd1, "lw no alineado detiene");
        check({31'd0, h_f3}, 32'd1, "opcode desconocido detiene");
        check({31'd0, h_f4}, 32'd1, "sw fuera de rango detiene");
        check({31'd0, h_f5}, 32'd1, "PC fuera de la ROM detiene");
        check(u_f4.u_dmem.u_ram.ram[0], 32'd0, "sw invalido no escribe la RAM");
        check(u_main.u_dmem.u_ram.ram[0], 32'd13, "RAM palabra 0 = 13");
        check(u_main.u_dmem.u_ram.ram[1], 32'd7,  "RAM palabra 1 = 7");
        sel = 5'd21; #1;
        check(rg_f1, 32'd0, "f1 no ejecuta lo siguiente");
        check(rg_f2, 32'd0, "f2 no ejecuta lo siguiente");
        check(rg_f3, 32'd0, "f3 no ejecuta lo siguiente");
        check(rg_f4, 32'd0, "f4 no ejecuta lo siguiente");
        sel = 5'd9; #1;
        check(rg_f1, 32'd0, "lw invalido no escribe $t1");
        check(rg_f2, 32'd0, "lw no alineado no escribe $t1");
        sel = 5'd10; #1;
        check(rg_f3, 32'd7, "f3 conserva $t2 antes de la falla");
        check(rg_f5, 32'd7, "f5 ejecuto la primera instruccion");
        sel = 5'd11; #1;
        check(rg_f5, 32'd8, "f5 ejecuto la segunda instruccion");
        check({28'd0, st_f1}, 32'd15, "estado HALT = 15");
        check({29'd0, fc_f5}, 32'd1, "codigo 1: PC invalido");
        check({29'd0, fc_f3}, 32'd2, "codigo 2: opcode ilegal");
        check({29'd0, fc_f6}, 32'd3, "codigo 3: funct ilegal");
        check({31'd0, h_f6}, 32'd1, "funct ilegal detiene");
        check({29'd0, fc_f1}, 32'd4, "codigo 4: lw invalido");
        check({29'd0, fc_f2}, 32'd4, "codigo 4: lw no alineado");
        check({29'd0, fc_f4}, 32'd4, "codigo 4: sw invalido");

        // Nuevas fallas (E/S)
        check({31'd0, h_f7}, 32'd1, "sw a SW (solo lectura) detiene");
        check({29'd0, fc_f7}, 32'd4, "codigo 4: sw a registro de solo lectura");
        check({31'd0, h_f8}, 32'd1, "lw de 0x4000 (sin registro) detiene");
        check({29'd0, fc_f8}, 32'd4, "codigo 4: lw zona E/S sin registro");
        sel = 5'd21; #1;
        check(rg_f7, 32'd0, "f7 no ejecuta lo siguiente");
        check(rg_f8, 32'd0, "f8 no ejecuta lo siguiente");

        // Programa de E/S y framebuffer
        check({31'd0, h_io}, 32'd0, "prog_io no se detiene");
        check({8'd0, hex_io}, 32'h0ABC, "sw a HEX llega al registro");
        sel = 5'd16; #1; check(rg_io, 32'h0ABC, "lw HEX");
        sel = 5'd17; #1; check(rg_io, 32'h02A5, "lw SW");
        sel = 5'd18; #1; check(rg_io, 32'd1,    "lw KEY");
        sel = 5'd19; #1; check(rg_io, 32'h1234, "lw CUADROS");
        sel = 5'd20; #1; check(rg_io, 32'h0F0F, "lw pixel 0");
        sel = 5'd21; #1; check(rg_io, 32'h0ABC, "lw ultimo pixel");
        sel = 5'd22; #1; check(rg_io, 32'h0FFF, "pixel guarda solo 12 bits");
        sel = 5'd23; #1; check(rg_io, 32'h0ABC, "lw RAM tras leer framebuffer");
        check(u_io.u_dmem.u_fb.mem[0],    32'h0F0F, "framebuffer[0]");
        check(u_io.u_dmem.u_fb.mem[1023], 32'h0ABC, "framebuffer[1023]");
        check(fb_io, 32'h0ABC, "puerto VGA lee el ultimo pixel");
        check(u_io.u_dmem.u_ram.ram[0], 32'h0ABC, "RAM[0]");

        // El reset saca de HALT y limpia registros
        @(negedge clk) rst = 1'b1;
        repeat (2) @(negedge clk);
        rst = 1'b0;
        #1;
        check({31'd0, h_f1}, 32'd0, "reset sale de HALT");
        sel = 5'd8; #1;
        check(rg_m, 32'd0, "reset limpia registros");

        if (errores == 0)
            $display("PASA: MIPS multiciclo sin errores");
        else
            $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
