// DE10_Top - Envoltura de MIPS_Top para la DE10-Lite (MAX 10 10M50DAF484C7G)
//
// CONTROLES
//   KEY[0]    Reset (activo en bajo)
//   KEY[1]    Paso (activo en bajo, con antirrebote)
//   SW[0]     0 = paso manual | 1 = ejecucion continua
//   SW[1]     (paso manual) 0 = un paso = una ETAPA (estado) | 1 = un paso = una INSTRUCCION completa
//   SW[3:2]   reservado para seleccion de velocidad del JUEGO (no frena el reloj del MIPS)
//   SW[4]     1 = HEX3..HEX0 muestran el registro HEX del programa (0x4004); 0 = depuracion (SW[9:8])
//   SW[5],SW[6],SW[7]  los lee el juego (izquierda, derecha, salir)
//   SW[9:8]   dato en HEX3..HEX0: 00 = PC[15:0] | 01 = IR[31:16] | 10 = IR[15:0] | 11 = ALUOut[15:0]
//
// DISPLAYS
//   HEX3..HEX0  dato elegido con SW[9:8] (por defecto PC en hexadecimal)
//   HEX4        estado de la FSM: 0=FETCH 1=DEC 2=EXR 3=WBR 4=EXI 5=WBI 6=ADDR
//               7=LW 8=WBLW 9=SW A=BR B=J F=HALT
//   HEX5        codigo de falla: 0 sin falla | 1 PC invalido | 2 opcode ilegal
//               | 3 funct ilegal | 4 acceso invalido a datos
//               (el punto decimal de HEX5 se enciende en HALT)
//
// LEDR
//   LEDR[3:0]   estado de la FSM (binario)
//   LEDR[4]     ejecutando una instruccion completa (paso por instruccion en curso)
//   LEDR[5]     destello cada vez que se habilita un ciclo
//   LEDR[6]     modo continuo
//   LEDR[8:7]   codigo de falla (2 bits bajos; el codigo completo esta en HEX5)
//   LEDR[9]     HALT (falla o fin del programa)
module DE10_Top #(
    parameter ROM_BYTES = 4096,
    parameter INIT_FILE = "programa.hex",    // copiar SRC/hex/programa.hex a la carpeta del proyecto Quartus
    parameter DEB_MAX   = 1_000_000          // antirrebote: 20 ms a 50 MHz (se reduce solo en simulacion)
)(
    input         MAX10_CLK1_50,
    input  [1:0]  KEY,
    input  [9:0]  SW,
    output [9:0]  LEDR,
    output [7:0]  HEX0,
    output [7:0]  HEX1,
    output [7:0]  HEX2,
    output [7:0]  HEX3,
    output [7:0]  HEX4,
    output [7:0]  HEX5,
    // VGA
    output [3:0]  VGA_R,
    output [3:0]  VGA_G,
    output [3:0]  VGA_B,
    output        VGA_HS,
    output        VGA_VS
);
    wire clk = MAX10_CLK1_50;

    // ---------------- Reset sincronizado ----------------
    reg [1:0] rst_sync = 2'b11;
    always @(posedge clk) rst_sync <= {rst_sync[0], ~KEY[0]};
    wire rst = rst_sync[1];

    // ---------------- Controles ----------------
    wire sw_run  = SW[0];
    wire sw_inst = SW[1];
    // SW[3:2] ya no se usa para reducir la frecuencia del procesador.
    // El MIPS debe ejecutar a 50 MHz; la velocidad del juego se controla en el ASM.
    wire [1:0] dsel  = SW[9:8];

    wire press;
    debounce_pulse #(.CNT_MAX(DEB_MAX)) u_deb (.clk(clk), .rst(rst), .btn_n(KEY[1]), .pulse(press));

    // ---------------- Habilitacion de avance ----------------
    wire [31:0] dbg_pc, dbg_pc_ir, dbg_ir, dbg_A, dbg_B, dbg_aluout, dbg_mdr;
    wire [3:0]  state;
    wire        halt;
    wire [2:0]  fault_code;

    // Paso por instruccion: avanza estados hasta volver a FETCH (estado 0)
    reg  stepping;
    wire do_stage      = ~sw_run & ~sw_inst & press;
    wire do_inst_start = ~sw_run &  sw_inst & press;
    // Ejecucion continua a 50 MHz; el modo manual conserva el avance por KEY[1].
    wire en = sw_run ? 1'b1
                     : (do_stage | do_inst_start | (stepping & (state != 4'd0) & ~halt));

    always @(posedge clk) begin
        if (rst || sw_run)                          stepping <= 1'b0;
        else if (do_inst_start && !halt)            stepping <= 1'b1;
        else if (stepping && (state == 4'd0 || halt)) stepping <= 1'b0;
    end

    // ---------------- Perifericos: sincronizacion y VGA ----------------
    reg [9:0] sw_s1, sw_s2;
    reg [1:0] key_s1, key_s2;
    always @(posedge clk) begin
        sw_s1 <= SW;       sw_s2 <= sw_s1;
        key_s1 <= ~KEY;    key_s2 <= key_s1;       // 1 = presionado
    end

    wire [9:0]  fb_addr;
    wire [11:0] fb_data;
    wire        frame_tick;
    reg  [15:0] cuadros;
    initial cuadros = 16'd0;
    always @(posedge clk) begin
        if (rst)             cuadros <= 16'd0;
        else if (frame_tick) cuadros <= cuadros + 16'd1;
    end

    vga_fb u_vga (
        .clk(clk), .rst(rst), .fb_addr(fb_addr), .fb_data(fb_data),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .frame_tick(frame_tick)
    );

    wire [23:0] hex_reg;

    // ---------------- Procesador ----------------
    MIPS_Top #(.ROM_BYTES(ROM_BYTES), .INIT_FILE(INIT_FILE)) u_mips (
        .clk(clk), .rst(rst), .en(en),
        .dbg_pc(dbg_pc), .dbg_pc_ir(dbg_pc_ir), .dbg_ir(dbg_ir),
        .dbg_state(state), .dbg_A(dbg_A), .dbg_B(dbg_B), .dbg_aluout(dbg_aluout),
        .dbg_mdr(dbg_mdr),
        .dbg_reg_addr(5'd0), .dbg_reg_data(),
        .fault_code(fault_code), .halt(halt),
        .sw_in(sw_s2), .key_in(key_s2), .cuadros_in(cuadros), .hex_reg(hex_reg),
        .fb_addr(fb_addr), .fb_data(fb_data)
    );

    // ---------------- Displays ----------------
    reg [15:0] disp16;
    always @(*) begin
        if (SW[4]) disp16 = hex_reg[15:0];
        else
        case (dsel)
            2'b00:   disp16 = dbg_pc[15:0];
            2'b01:   disp16 = dbg_ir[31:16];
            2'b10:   disp16 = dbg_ir[15:0];
            default: disp16 = dbg_aluout[15:0];
        endcase
    end

    wire [6:0] s0, s1, s2, s3, s4, s5;
    hex7seg d0 (.d(disp16[3:0]),   .seg(s0));
    hex7seg d1 (.d(disp16[7:4]),   .seg(s1));
    hex7seg d2 (.d(disp16[11:8]),  .seg(s2));
    hex7seg d3 (.d(disp16[15:12]), .seg(s3));
    hex7seg d4 (.d(state),         .seg(s4));
    hex7seg d5 (.d({1'b0, fault_code}), .seg(s5));

    assign HEX0 = {1'b1, s0};
    assign HEX1 = {1'b1, s1};
    assign HEX2 = {1'b1, s2};
    assign HEX3 = {1'b1, s3};
    assign HEX4 = {1'b1, s4};
    assign HEX5 = {~halt, s5};          // punto decimal encendido (bajo) en HALT

    // ---------------- LEDs ----------------
    reg [21:0] stretch;                 // alarga el destello de "ciclo habilitado" (~80 ms)
    always @(posedge clk) begin
        if (rst)           stretch <= 22'd0;
        else if (en)       stretch <= {22{1'b1}};
        else if (stretch != 22'd0) stretch <= stretch - 22'd1;
    end

    assign LEDR[3:0] = state;
    assign LEDR[4]   = stepping;
    assign LEDR[5]   = (stretch != 22'd0);
    assign LEDR[6]   = sw_run;
    assign LEDR[8:7] = fault_code[1:0];
    assign LEDR[9]   = halt;
endmodule
