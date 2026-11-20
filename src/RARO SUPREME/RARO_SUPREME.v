module RARO_SUPREME(
    input  [22:0] instruccion,
    output [31:0] DD,
    output ZF
);
    wire [5:0] DROM = instruccion[22:17];
    wire [5:0] DRAM = instruccion[16:11];
    wire WE = instruccion[10];
    wire [5:0] DataIn = instruccion[9:4];
    wire [3:0] OP = instruccion[3:0];

    wire [31:0] A, B;

    ROM moduleROM (.DirL(DROM), .Data(A));
    RAM moduleRAM (.DirL(DRAM), .we(WE), .DataIn({26'b0, DataIn}), .DataOut(B));
    MIPSALU moduleALU (.ALUctl(OP), .A(A), .B(B), .ALUOut(DD), .Zero(ZF));

endmodule


module SISTEMA_RARO(
    input [3:0] selector,  
    output [22:0] instruccion,
    output [31:0] DD,
    output ZF
);
    ROM_INSTRUCCIONES moduleIns (.direccion(selector), .instruccion(instruccion));
    RARO_SUPREME moduleSupreme (.instruccion(instruccion), .DD(DD), .ZF(ZF));
endmodule