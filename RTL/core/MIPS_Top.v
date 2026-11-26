// MIPS_Top.v  -  MIPS multiciclo de 32 bits (12 instrucciones)
// Todo corre con el reloj de 50 MHz; "en" avanza un estado de la FSM.
// Mapa de direcciones de datos:
//   0x0000 .. 0x0FFF : RAM de datos (4 KiB)
//   0x1000 .. 0x1FFF : Framebuffer VGA 32x32 (addr = 0x1000 + 128*y + 4*x)
//   0x4000 .. 0x4FFF : Espacio reservado E/S de la tarjeta (HEX, LEDR, SW, KEY, CUADROS)
module MIPS_Top #(
    parameter ROM_BYTES = 4096,
    parameter INIT_FILE = "programa.hex",
    parameter RAM_BYTES = 4096,
    parameter DATA_FILE = ""
)(
    input         clk,
    input         rst,           // reset sincrono, activo en alto
    input         en,            // habilitador global (un estado por pulso)

    // Bus de escritura hacia el framebuffer VGA (0x1000..0x1FFF)
    output        fb_we,
    output [9:0]  fb_addr,
    output [11:0] fb_wdata,

    // Observacion (LED, displays, Signal Tap, testbench)
    output [31:0] dbg_pc,
    output [31:0] dbg_pc_ir,
    output [31:0] dbg_ir,
    output [3:0]  dbg_state,
    output [31:0] dbg_A,
    output [31:0] dbg_B,
    output [31:0] dbg_aluout,
    output [31:0] dbg_mdr,
    input  [4:0]  dbg_reg_addr,  // registro a mostrar
    output [31:0] dbg_reg_data,
    output [2:0]  fault_code,    // causa del HALT (ver control_fsm)
    output        halt
);
    // ---------------- Registros de arquitectura e intermedios ----------------
    reg [31:0] PC;
    reg [31:0] PC_IR;      // PC de la instruccion actual
    reg [31:0] IR;
    reg [31:0] A, B;
    reg [31:0] ALUOut;
    wire [31:0] MDR;       // registro de salida de la memoria de datos

    // ---------------- Campos de la instruccion ----------------
    wire [5:0]  opcode = IR[31:26];
    wire [4:0]  rs     = IR[25:21];
    wire [4:0]  rt     = IR[20:16];
    wire [4:0]  rd     = IR[15:11];
    wire [5:0]  funct  = IR[5:0];
    wire [15:0] imm    = IR[15:0];
    wire [25:0] jidx   = IR[25:0];

    // ---------------- Senales de control ----------------
    wire        PCWrite, IRWrite, PCIRWrite, ALUSrcA, ExtOp;
    wire        RegWrite, RegDst, MemtoReg, MemRead, MemWrite, Halt;
    wire [1:0]  PCSource, ALUSrcB, ALUOp;
    wire [3:0]  state;
    wire [3:0]  ALUControl;
    wire        illegal_funct, mem_falla, zero;

    // PC invalido: desalineado o sin espacio para 4 bytes en la ROM
    wire pc_bad = (PC[1:0] != 2'b00) || (PC > (ROM_BYTES - 4));

    control_fsm u_ctrl (
        .clk(clk), .rst(rst), .en(en),
        .opcode(opcode), .pc_bad(pc_bad), .illegal_funct(illegal_funct),
        .zero(zero), .mem_falla(mem_falla),
        .PCWrite(PCWrite), .PCSource(PCSource),
        .IRWrite(IRWrite), .PCIRWrite(PCIRWrite),
        .ALUSrcA(ALUSrcA), .ALUSrcB(ALUSrcB), .ALUOp(ALUOp), .ExtOp(ExtOp),
        .RegWrite(RegWrite), .RegDst(RegDst), .MemtoReg(MemtoReg),
        .MemRead(MemRead), .MemWrite(MemWrite),
        .Halt(Halt), .state(state), .fault_code(fault_code)
    );

    alu_control u_aluctl (
        .ALUOp(ALUOp), .funct(funct),
        .ALUControl(ALUControl), .illegal(illegal_funct)
    );

    // ---------------- Memoria de instrucciones (byte, big-endian) ----------------
    wire [31:0] instr;
    wire [7:0]  ib0, ib1, ib2, ib3;

    memoria_instrucciones #(.MEM_BYTES(ROM_BYTES), .ARCHIVO(INIT_FILE)) u_imem (
        .dir(PC), .instr(instr),
        .byte0(ib0), .byte1(ib1), .byte2(ib2), .byte3(ib3)
    );

    // ---------------- Banco de registros ----------------
    wire [31:0] rd1, rd2;
    wire [4:0]  wa = RegDst ? rd : rt;
    wire [31:0] wd = MemtoReg ? MDR : ALUOut;

    banco_registros u_rf (
        .clk(clk), .rst(rst), .en(en),
        .we(RegWrite), .ra1(rs), .ra2(rt),
        .wa(wa), .wd(wd),
        .rd1(rd1), .rd2(rd2),
        .dbg_addr(dbg_reg_addr), .dbg_data(dbg_reg_data)
    );

    // ---------------- Extension de inmediato y ALU ----------------
    wire [31:0] imm_ext;
    extension u_ext (.in(imm), .ext_cero(ExtOp), .y(imm_ext));

    wire [31:0] alu_a = ALUSrcA ? A : PC;
    reg  [31:0] alu_b;

    always @(*) begin
        case (ALUSrcB)
            2'b00:   alu_b = B;
            2'b01:   alu_b = imm_ext;
            2'b11:   alu_b = imm_ext << 2;
            default: alu_b = 32'd0;
        endcase
    end

    wire [31:0] alu_result;

    alu u_alu (.a(alu_a), .b(alu_b), .op(ALUControl), .y(alu_result), .zero(zero));

    // ---------------- Decodificacion de direcciones y memoria de datos ----------------
    wire aligned = (ALUOut[1:0] == 2'b00);
    wire sel_ram = aligned && (ALUOut < RAM_BYTES);                                  // 0x0000..0x0FFF
    wire sel_fb  = aligned && (ALUOut >= 32'h0000_1000) && (ALUOut < 32'h0000_2000); // 0x1000..0x1FFF
    wire sel_io  = aligned && (ALUOut >= 32'h0000_4000) && (ALUOut < 32'h0000_5000); // 0x4000..0x4FFF

    wire dmem_falla;

    memoria_datos #(.RAM_BYTES(RAM_BYTES), .INIT_FILE(DATA_FILE)) u_dmem (
        .clk(clk), .en(en),
        .addr(ALUOut), .wdata(B),
        .re(MemRead && sel_ram), .we(MemWrite && sel_ram),
        .mdr(MDR), .falla(dmem_falla)
    );

    assign mem_falla = (MemRead || MemWrite) && !(sel_ram || sel_fb || sel_io);

    // Senales de escritura hacia el framebuffer VGA
    assign fb_we    = en && MemWrite && sel_fb;
    assign fb_addr  = ALUOut[11:2];
    assign fb_wdata = B[11:0];

    // ---------------- Siguiente PC ----------------
    reg [31:0] pc_next;
    always @(*) begin
        case (PCSource)
            2'b00:   pc_next = PC + 32'd4;
            2'b01:   pc_next = ALUOut;
            2'b10:   pc_next = {PC[31:28], jidx, 2'b00};
            default: pc_next = PC + 32'd4;
        endcase
    end

    // ---------------- Actualizacion de registros (reloj comun con en) ----------------
    always @(posedge clk) begin
        if (rst) begin
            PC     <= 32'd0;
            PC_IR  <= 32'd0;
            IR     <= 32'd0;
            A      <= 32'd0;
            B      <= 32'd0;
            ALUOut <= 32'd0;
        end else if (en) begin
            if (PCIRWrite) PC_IR <= PC;
            if (PCWrite)   PC    <= pc_next;
            if (IRWrite)   IR    <= instr;

            A      <= rd1;
            B      <= rd2;
            ALUOut <= alu_result;
        end
    end

    // ---------------- Observacion ----------------
    assign dbg_pc     = PC;
    assign dbg_pc_ir  = PC_IR;
    assign dbg_ir     = IR;
    assign dbg_state  = state;
    assign dbg_A      = A;
    assign dbg_B      = B;
    assign dbg_aluout = ALUOut;
    assign dbg_mdr    = MDR;
    assign halt       = Halt;
endmodule
