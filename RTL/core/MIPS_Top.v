
module MIPS_Top #(
    parameter ROM_BYTES = 64,
    parameter INIT_FILE = "SRC/prog_R.hex"
)(
    input         clk,
    input         rst,           // reset sincrono, activo en alto

    // Observacion (LED, displays, Signal Tap, testbench)
    output [31:0] dbg_pc,
    output [31:0] dbg_pc_ir,
    output [31:0] dbg_ir,
    output [3:0]  dbg_state,
    output [31:0] dbg_A,
    output [31:0] dbg_B,
    output [31:0] dbg_aluout,
    output        halt
);
    // ---------------- Registros de arquitectura e intermedios ----------------
    reg [31:0] PC;
    reg [31:0] PC_IR;      // PC de la instruccion actual
    reg [31:0] IR;         // palabra de instruccion ensamblada con 4 bytes
    reg [31:0] A, B;       // operandos
    reg [31:0] ALUOut;     // resultado de ALU

    // ---------------- Campos de la instruccion ----------------
    wire [5:0]  opcode = IR[31:26];
    wire [4:0]  rs     = IR[25:21];
    wire [4:0]  rt     = IR[20:16];
    wire [4:0]  rd     = IR[15:11];
    wire [5:0]  funct  = IR[5:0];
    wire [15:0] imm    = IR[15:0];
    wire [25:0] jidx   = IR[25:0];

    // ---------------- Senales de control ----------------
    wire        PCWrite, IRWrite, PCIRWrite, ALUSrcA, RegWrite, RegDst, Halt;
    wire [1:0]  PCSource, IRB, ALUSrcB, ALUOp;
    wire [3:0]  state;
    wire [3:0]  ALUControl;
    wire        illegal_funct;

    // PC invalido: desalineado o sin espacio para 4 bytes en la ROM
    wire pc_bad = (PC[1:0] != 2'b00) || (PC > (ROM_BYTES - 4));

    control_fsm u_ctrl (
        .clk(clk), .rst(rst),
        .opcode(opcode), .pc_bad(pc_bad), .illegal_funct(illegal_funct),
        .PCWrite(PCWrite), .PCSource(PCSource),
        .IRWrite(IRWrite), .IRB(IRB), .PCIRWrite(PCIRWrite),
        .ALUSrcA(ALUSrcA), .ALUSrcB(ALUSrcB), .ALUOp(ALUOp),
        .RegWrite(RegWrite), .RegDst(RegDst),
        .Halt(Halt), .state(state)
    );

    alu_control u_aluctl (
        .ALUOp(ALUOp), .funct(funct),
        .ALUControl(ALUControl), .illegal(illegal_funct)
    );

    // ---------------- Memoria de instrucciones (1 byte por lectura) ----------------
    wire [31:0] rom_addr = {PC[31:2], IRB};
    wire [7:0]  rom_byte;

    imem #(.ROM_BYTES(ROM_BYTES), .INIT_FILE(INIT_FILE)) u_imem (
        .addr(rom_addr), .data(rom_byte)
    );

    // ---------------- Banco de registros ----------------
    wire [31:0] rd1, rd2;
    wire [4:0]  wa = RegDst ? rd : rt;

    regfile u_rf (
        .clk(clk), .rst(rst),
        .we(RegWrite), .ra1(rs), .ra2(rt),
        .wa(wa), .wd(ALUOut),
        .rd1(rd1), .rd2(rd2)
    );

    // ---------------- Extension de inmediato y ALU ----------------
    wire [31:0] imm_sext = {{16{imm[15]}}, imm};
    wire [31:0] imm_zext = {16'b0, imm};      // ori (siguiente fase); ExtOp = 0
    wire [31:0] alu_a = ALUSrcA ? A : PC;
    reg  [31:0] alu_b;

    always @(*) begin
        case (ALUSrcB)
            2'b00:   alu_b = B;
            2'b01:   alu_b = imm_sext;           // (ExtOp se agrega con tipo I)
            2'b11:   alu_b = imm_sext << 2;
            default: alu_b = 32'd0;
        endcase
    end

    wire [31:0] alu_result;
    wire        zero;

    alu u_alu (
        .A(alu_a), .B(alu_b), .ALUControl(ALUControl),
        .Result(alu_result), .Zero(zero)
    );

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

    // ---------------- Actualizacion de registros (reloj comun con habilitaciones) ----------------
    always @(posedge clk) begin
        if (rst) begin
            PC     <= 32'd0;
            PC_IR  <= 32'd0;
            IR     <= 32'd0;
            A      <= 32'd0;
            B      <= 32'd0;
            ALUOut <= 32'd0;
        end else begin
            if (PCIRWrite) PC_IR <= PC;
            if (PCWrite)   PC    <= pc_next;

            if (IRWrite) begin
                case (IRB)
                    2'd0: IR[31:24] <= rom_byte;
                    2'd1: IR[23:16] <= rom_byte;
                    2'd2: IR[15:8]  <= rom_byte;
                    2'd3: IR[7:0]   <= rom_byte;
                endcase
            end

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
    assign halt       = Halt;
endmodule
