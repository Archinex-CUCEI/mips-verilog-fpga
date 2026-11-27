// Unidad de control (FSM multiciclo) - conjunto completo de 12 instrucciones
// Una transicion de estado por cada pulso de en (habilitador global).
//
// Ciclos por instruccion:
//   tipo R : FETCH, DEC, EXR, WBR            (4)
//   addi/ori: FETCH, DEC, EXI, WBI           (4)
//   lw     : FETCH, DEC, ADDR, LW, WBLW      (5)
//   sw     : FETCH, DEC, ADDR, SW            (4)
//   beq/bne: FETCH, DEC, BR                  (3)
//   j      : FETCH, DEC, J                   (3)
//
// Cualquier PC invalido, opcode desconocido, funct ilegal o acceso invalido a
// memoria de datos lleva a HALT (estado 15) sin escribir; solo el reset sale.
module control_fsm (
    input            clk,
    input            rst,
    input            en,
    input      [5:0] opcode,
    input            pc_bad,        // PC desalineado o fuera de la ROM (valido en FETCH)
    input            illegal_funct, // funct no soportado (valido en EXR)
    input            zero,          // bandera de la ALU (valida en BR)
    input            mem_falla,     // acceso invalido a memoria de datos (valido en LW y SW)

    output reg       PCWrite,
    output reg [1:0] PCSource,      // 00 PC+4 | 01 ALUOut | 10 jump
    output reg       IRWrite,
    output reg       PCIRWrite,
    output reg       ALUSrcA,       // 0 PC | 1 A
    output reg [1:0] ALUSrcB,       // 00 B | 01 imm | 11 imm<<2
    output reg [1:0] ALUOp,         // 00 suma | 01 resta | 10 funct | 11 OR
    output reg       ExtOp,         // 1 = extension con ceros (ori)
    output reg       RegWrite,
    output reg       RegDst,        // 0 rt | 1 rd
    output reg       MemtoReg,      // 0 ALUOut | 1 MDR
    output reg       MemRead,
    output reg       MemWrite,
    output reg       Halt,
    output reg [3:0] state,
    output reg [2:0] fault_code     // 0 ninguna | 1 PC invalido | 2 opcode ilegal | 3 funct ilegal | 4 acceso invalido a datos
);
    localparam OP_R    = 6'h00,
               OP_J    = 6'h02,
               OP_BEQ  = 6'h04,
               OP_BNE  = 6'h05,
               OP_ADDI = 6'h09,
               OP_ORI  = 6'h0D,
               OP_LW   = 6'h23,
               OP_SW   = 6'h2B;

    localparam FETCH = 4'd0,
               DEC   = 4'd1,
               EXR   = 4'd2,
               WBR   = 4'd3,
               EXI   = 4'd4,
               WBI   = 4'd5,
               ADDR  = 4'd6,
               LW    = 4'd7,
               WBLW  = 4'd8,
               SW    = 4'd9,
               BR    = 4'd10,
               J     = 4'd11,
               HALT  = 4'd15;

    reg [3:0] next_state;

    // Registro de estado: avanza solo con en
    always @(posedge clk) begin
        if (rst) begin
            state      <= FETCH;
            fault_code <= 3'd0;
        end else if (en) begin
            state <= next_state;
            // Se guarda la causa en el momento en que se entra a HALT
            if (next_state == HALT && state != HALT) begin
                case (state)
                    FETCH:   fault_code <= 3'd1;
                    DEC:     fault_code <= 3'd2;
                    EXR:     fault_code <= 3'd3;
                    LW, SW:  fault_code <= 3'd4;
                    default: fault_code <= 3'd7;
                endcase
            end
        end
    end

    // Siguiente estado
    always @(*) begin
        next_state = HALT;
        case (state)
            FETCH: next_state = pc_bad ? HALT : DEC;
            DEC: begin
                case (opcode)
                    OP_R:               next_state = EXR;
                    OP_ADDI, OP_ORI:    next_state = EXI;
                    OP_LW, OP_SW:       next_state = ADDR;
                    OP_BEQ, OP_BNE:     next_state = BR;
                    OP_J:               next_state = J;
                    default:            next_state = HALT;
                endcase
            end
            EXR:  next_state = illegal_funct ? HALT : WBR;
            WBR:  next_state = FETCH;
            EXI:  next_state = WBI;
            WBI:  next_state = FETCH;
            ADDR: next_state = (opcode == OP_LW) ? LW : SW;
            LW:   next_state = mem_falla ? HALT : WBLW;
            WBLW: next_state = FETCH;
            SW:   next_state = mem_falla ? HALT : FETCH;
            BR:   next_state = FETCH;
            J:    next_state = FETCH;
            default: next_state = HALT;
        endcase
    end

    // Salidas de control
    always @(*) begin
        PCWrite   = 1'b0;
        PCSource  = 2'b00;
        IRWrite   = 1'b0;
        PCIRWrite = 1'b0;
        ALUSrcA   = 1'b0;
        ALUSrcB   = 2'b00;
        ALUOp     = 2'b00;
        ExtOp     = 1'b0;
        RegWrite  = 1'b0;
        RegDst    = 1'b0;
        MemtoReg  = 1'b0;
        MemRead   = 1'b0;
        MemWrite  = 1'b0;
        Halt      = 1'b0;
        case (state)
            FETCH: begin
                // Con PC invalido no se carga el IR ni se mueve el PC
                if (!pc_bad) begin
                    IRWrite   = 1'b1;
                    PCIRWrite = 1'b1;
                    PCWrite   = 1'b1;
                    PCSource  = 2'b00;
                end
            end
            DEC:  begin ALUSrcA = 1'b0; ALUSrcB = 2'b11; ALUOp = 2'b00; end   // destino de salto en ALUOut
            EXR:  begin ALUSrcA = 1'b1; ALUSrcB = 2'b00; ALUOp = 2'b10; end
            WBR:  begin RegWrite = 1'b1; RegDst = 1'b1; MemtoReg = 1'b0; end
            EXI:  begin
                ALUSrcA = 1'b1; ALUSrcB = 2'b01;
                if (opcode == OP_ORI) begin ALUOp = 2'b11; ExtOp = 1'b1; end
                else                  begin ALUOp = 2'b00; ExtOp = 1'b0; end
            end
            WBI:  begin RegWrite = 1'b1; RegDst = 1'b0; MemtoReg = 1'b0; end
            ADDR: begin ALUSrcA = 1'b1; ALUSrcB = 2'b01; ALUOp = 2'b00; end
            LW:   begin MemRead = 1'b1; end
            WBLW: begin RegWrite = 1'b1; RegDst = 1'b0; MemtoReg = 1'b1; end
            SW:   begin MemWrite = 1'b1; end
            BR:   begin
                ALUSrcA = 1'b1; ALUSrcB = 2'b00; ALUOp = 2'b01;
                PCSource = 2'b01;
                PCWrite  = (opcode == OP_BEQ) ? zero : ~zero;
            end
            J:    begin PCWrite = 1'b1; PCSource = 2'b10; end
            HALT: begin Halt = 1'b1; end
            default: begin Halt = 1'b1; end
        endcase
    end
endmodule
