`timescale 1ns/1ps
// Banco de pruebas del MIPS_Top multiciclo (solo tipo R).
// Ejecutar desde la raiz del repositorio:
//   iverilog -o sim RTL/*.v VERIF/tb_MIPS_Top_R.v && vvp sim
module tb_MIPS_Top_R;
    reg clk = 1'b0;
    reg rst = 1'b1;

    wire [31:0] dbg_pc, dbg_pc_ir, dbg_ir, dbg_A, dbg_B, dbg_aluout;
    wire [3:0]  dbg_state;
    wire        halt;

    MIPS_Top #(.ROM_BYTES(64), .INIT_FILE("SRC/prog_R.hex")) dut (
        .clk(clk), .rst(rst),
        .dbg_pc(dbg_pc), .dbg_pc_ir(dbg_pc_ir), .dbg_ir(dbg_ir),
        .dbg_state(dbg_state), .dbg_A(dbg_A), .dbg_B(dbg_B),
        .dbg_aluout(dbg_aluout), .halt(halt)
    );

    always #5 clk = ~clk;

    integer errors = 0;
    integer cycles = 0;

    task check;
        input [255:0] name;
        input [31:0]  got;
        input [31:0]  exp;
        begin
            if (got === exp) $display("  OK   %0s = 0x%08h", name, got);
            else begin
                $display("  FAIL %0s = 0x%08h (esperado 0x%08h)", name, got, exp);
                errors = errors + 1;
            end
        end
    endtask

    // Traza por ciclo: estado, PC, IR, operandos y ALUOut
    always @(posedge clk) begin
        if (!rst) begin
            cycles = cycles + 1;
            $display("t=%0t st=%0d PC=%08h PC_IR=%08h IR=%08h A=%08h B=%08h ALUOut=%08h halt=%b",
                     $time, dbg_state, dbg_pc, dbg_pc_ir, dbg_ir, dbg_A, dbg_B, dbg_aluout, halt);
        end
    end

    initial begin
        $dumpfile("VERIF/tb_MIPS_Top_R.vcd");
        $dumpvars(0, tb_MIPS_Top_R);

        // Reset: todos los registros en cero
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 1'b0;
        // Entradas precargadas solo para esta prueba (aun no hay addi/ori/lw)
        dut.u_rf.regs[8] = 32'd5;   // $t0
        dut.u_rf.regs[9] = 32'd3;   // $t1

        // Esperar HALT (la primera palabra vacia, 0x00000000, funct ilegal, detiene la CPU)
        while (!halt && cycles < 200) @(posedge clk);
        @(posedge clk);

        $display("---- Resultados ----");
        check("$t2 add",        dut.u_rf.regs[10], 32'd8);
        check("$t3 sub",        dut.u_rf.regs[11], 32'd2);
        check("$t4 and",        dut.u_rf.regs[12], 32'd1);
        check("$t5 or",         dut.u_rf.regs[13], 32'd7);
        check("$t6 slt 3<5",    dut.u_rf.regs[14], 32'd1);
        check("$t7 slt 5<3",    dut.u_rf.regs[15], 32'd0);
        check("$zero",          dut.u_rf.regs[0], 32'd0);
        check("$s0 sub -2",     dut.u_rf.regs[16], 32'hFFFFFFFE);
        check("$s1 slt signo",  dut.u_rf.regs[17], 32'd1);
        check("PC final",       dbg_pc, 32'd40);
        check("halt",           {31'b0, halt}, 32'd1);

        if (errors == 0) $display("PRUEBA TIPO R: PASS (%0d ciclos)", cycles);
        else             $display("PRUEBA TIPO R: FAIL (%0d errores)", errors);
        $finish;
    end
endmodule
