// Unidad de control (FSM multiciclo) - version solo tipo R
// Camino: F0->F1->F2->F3->DEC->EX_R->WB_R->F0   (7 ciclos)
// Cualquier opcode != 0, funct ilegal o PC invalido -> HALT.
module control_fsm (
    input            clk,
    input            rst,
    input      [5:0] opcode,
    input            pc_bad,        // PC desalineado o fuera de la ROM (valido en F0)
    input            illegal_funct, // funct no soportado (valido en EX_R)

    output reg       PCWrite,
    output reg [1:0] PCSource,      // 00 PC+4 | 01 ALUOut | 10 jump
    output reg       IRWrite,
    output reg [1:0] IRB,           // byte de IR a cargar
    output reg       PCIRWrite,
    output reg       ALUSrcA,       // 0 PC | 1 A
    output reg [1:0] ALUSrcB,       // 00 B | 01 imm | 11 imm<<2
    output reg [1:0] ALUOp,
    output reg       RegWrite,
    output reg       RegDst,        // 0 rt | 1 rd
    output reg       Halt,
    output reg [3:0] state
);
    localparam F0   = 4'd0,
               F1   = 4'd1,
               F2   = 4'd2,
               F3   = 4'd3,
               DEC  = 4'd4,
               EX_R = 4'd5,
               WB_R = 4'd6,
               HALT = 4'd15;

    reg [3:0] next_state;

    // Registro de estado
    always @(posedge clk) begin
        if (rst) state <= F0;
        else     state <= next_state;
    end

    // Siguiente estado
    always @(*) begin
        next_state = HALT;
        case (state)
            F0:   next_state = pc_bad ? HALT : F1;
            F1:   next_state = F2;
            F2:   next_state = F3;
            F3:   next_state = DEC;
            DEC:  next_state = (opcode == 6'h00) ? EX_R : HALT;
            EX_R: next_state = illegal_funct ? HALT : WB_R;
            WB_R: next_state = F0;
            default: next_state = HALT;
        endcase
    end

    // Salidas de control (Moore)
    always @(*) begin
        PCWrite   = 1'b0;
        PCSource  = 2'b00;
        IRWrite   = 1'b0;
        IRB       = 2'b00;
        PCIRWrite = 1'b0;
        ALUSrcA   = 1'b0;
        ALUSrcB   = 2'b00;
        ALUOp     = 2'b00;
        RegWrite  = 1'b0;
        RegDst    = 1'b0;
        Halt      = 1'b0;
        case (state)
            F0:   begin IRWrite = 1'b1; IRB = 2'd0; PCIRWrite = 1'b1; end
            F1:   begin IRWrite = 1'b1; IRB = 2'd1; end
            F2:   begin IRWrite = 1'b1; IRB = 2'd2; end
            F3:   begin IRWrite = 1'b1; IRB = 2'd3; PCWrite = 1'b1; PCSource = 2'b00; end
            DEC:  begin ALUSrcA = 1'b0; ALUSrcB = 2'b11; ALUOp = 2'b00; end
            EX_R: begin ALUSrcA = 1'b1; ALUSrcB = 2'b00; ALUOp = 2'b10; end
            WB_R: begin RegWrite = 1'b1; RegDst = 1'b1; end
            HALT: begin Halt = 1'b1; end
            default: begin Halt = 1'b1; end
        endcase
    end
endmodule
