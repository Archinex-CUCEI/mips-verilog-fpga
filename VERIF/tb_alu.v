`timescale 1ns/1ps
// Testbench autoverificable de alu y extension.
module tb_alu;
    reg  [31:0] a = 0, b = 0;
    reg  [3:0]  op = 0;
    wire [31:0] y;
    wire        zero;

    reg  [15:0] in16 = 0;
    reg         ext_cero = 0;
    wire [31:0] ext;

    alu       u_alu (.a(a), .b(b), .op(op), .y(y), .zero(zero));
    extension u_ext (.in(in16), .ext_cero(ext_cero), .y(ext));

    localparam AND = 4'b0000, OR = 4'b0001, ADD = 4'b0010, SUB = 4'b0110, SLT = 4'b0111;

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

    task alu_op;
        input [3:0]  o;
        input [31:0] x, z;
        begin
            op = o; a = x; b = z; #1;
        end
    endtask

    // Modelo de referencia escrito de otra forma (para las pruebas aleatorias)
    function [31:0] ref;
        input [3:0]  o;
        input [31:0] x, z;
        reg signed [31:0] sx, sz;
        begin
            sx = x; sz = z;
            case (o)
                AND: ref = x & z;
                OR:  ref = x | z;
                ADD: ref = x + z;
                SUB: ref = x + (~z) + 32'd1;
                SLT: ref = (sx < sz) ? 32'd1 : 32'd0;
                default: ref = 32'd0;
            endcase
        end
    endfunction

    reg [3:0] ops [0:4];
    reg [31:0] ra, rb;

    initial begin
        ops[0] = AND; ops[1] = OR; ops[2] = ADD; ops[3] = SUB; ops[4] = SLT;

        // ---- Valores de la prueba tipo R de la tarjeta: $t0=10, $t1=3 ----
        alu_op(ADD, 32'd10, 32'd3); check(y, 32'd13, "add 10+3");
        alu_op(SUB, 32'd10, 32'd3); check(y, 32'd7,  "sub 10-3");
        alu_op(AND, 32'd10, 32'd3); check(y, 32'd2,  "and 10&3");
        alu_op(OR,  32'd10, 32'd3); check(y, 32'd11, "or 10|3");
        alu_op(SLT, 32'd10, 32'd3); check(y, 32'd0,  "slt 10<3");
        alu_op(SLT, 32'd3, 32'd10); check(y, 32'd1,  "slt 3<10");

        // ---- Casos limite ----
        alu_op(ADD, 32'h7FFFFFFF, 32'd1);        check(y, 32'h80000000, "add desbordamiento");
        alu_op(ADD, 32'hFFFFFFFF, 32'd1);        check(y, 32'd0,        "add acarreo final");
        alu_op(SUB, 32'd0, 32'd1);               check(y, 32'hFFFFFFFF, "sub resultado negativo");
        alu_op(SUB, 32'h80000000, 32'd1);        check(y, 32'h7FFFFFFF, "sub desbordamiento");
        alu_op(AND, 32'hFFFF0000, 32'h00FFFF00); check(y, 32'h00FF0000, "and mascara");
        alu_op(OR,  32'hF0F0F0F0, 32'h0F0F0F0F); check(y, 32'hFFFFFFFF, "or complementarios");

        // slt es con signo
        alu_op(SLT, 32'hFFFFFFFF, 32'd1);        check(y, 32'd1, "slt -1 < 1");
        alu_op(SLT, 32'd1, 32'hFFFFFFFF);        check(y, 32'd0, "slt 1 < -1");
        alu_op(SLT, 32'h80000000, 32'h7FFFFFFF); check(y, 32'd1, "slt minimo < maximo");
        alu_op(SLT, 32'h7FFFFFFF, 32'h80000000); check(y, 32'd0, "slt maximo < minimo");
        alu_op(SLT, 32'd5, 32'd5);               check(y, 32'd0, "slt iguales");

        // ---- Bandera zero ----
        alu_op(SUB, 32'd7, 32'd7);  check({31'd0, zero}, 32'd1, "zero: 7-7");
        alu_op(SUB, 32'd7, 32'd6);  check({31'd0, zero}, 32'd0, "zero: 7-6");
        alu_op(ADD, 32'd0, 32'd0);  check({31'd0, zero}, 32'd1, "zero: 0+0");
        alu_op(ADD, 32'hFFFFFFFF, 32'd1); check({31'd0, zero}, 32'd1, "zero: acarreo da 0");
        alu_op(SLT, 32'd1, 32'd2);  check({31'd0, zero}, 32'd0, "zero con slt = 1");

        // ---- Codigo no usado ----
        alu_op(4'b1111, 32'd5, 32'd9); check(y, 32'd0, "op invalida da 0");

        // ---- Extension ----
        in16 = 16'h0005; ext_cero = 0; #1; check(ext, 32'h00000005, "signo positivo");
        in16 = 16'hFFFB; ext_cero = 0; #1; check(ext, 32'hFFFFFFFB, "signo negativo (-5)");
        in16 = 16'h8000; ext_cero = 0; #1; check(ext, 32'hFFFF8000, "signo 0x8000");
        in16 = 16'h7FFF; ext_cero = 0; #1; check(ext, 32'h00007FFF, "signo 0x7FFF");
        in16 = 16'hFFFB; ext_cero = 1; #1; check(ext, 32'h0000FFFB, "ceros 0xFFFB (ori)");
        in16 = 16'h8000; ext_cero = 1; #1; check(ext, 32'h00008000, "ceros 0x8000");
        in16 = 16'h0000; ext_cero = 1; #1; check(ext, 32'h00000000, "ceros 0");

        // ---- 500 pruebas aleatorias contra el modelo de referencia ----
        for (k = 0; k < 500; k = k + 1) begin
            ra = $random; rb = $random;
            alu_op(ops[k % 5], ra, rb);
            check(y, ref(ops[k % 5], ra, rb), "aleatoria");
            check({31'd0, zero}, (ref(ops[k % 5], ra, rb) == 0) ? 32'd1 : 32'd0, "zero aleatoria");
        end

        if (errores == 0)
            $display("PASA: ALU y extension sin errores");
        else
            $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
