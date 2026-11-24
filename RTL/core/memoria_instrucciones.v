// memoria_instrucciones.v  -  Memoria de instrucciones de 1 byte por direccion, big-endian
// La instruccion en la direccion dir es la palabra formada por los 4 bytes
//     mem[dir], mem[dir+1], mem[dir+2], mem[dir+3]
// con mem[dir] como el byte mas significativo (big-endian).
// - Lectura combinacional (el PC entra directo, sin reloj).
// - La imagen se carga con $readmemh desde un archivo con un byte por linea
//   (2 digitos hexadecimales). Los bytes no cargados valen 0.
// - Direccion no multiplo de 4 o fuera de MEM_BYTES: devuelve 0. El PC ya
//   detiene el procesador en esos casos (falla_fetch).
module memoria_instrucciones #(
    parameter         MEM_BYTES = 4096,
    parameter         ARCHIVO   = "programa.hex"
) (
    input  wire [31:0] dir,        // PC
    output wire [31:0] instr,
    output wire [7:0]  byte0,      // mem[dir]    (bits 31..24)
    output wire [7:0]  byte1,      // mem[dir+1]  (bits 23..16)
    output wire [7:0]  byte2,      // mem[dir+2]  (bits 15..8)
    output wire [7:0]  byte3       // mem[dir+3]  (bits 7..0)
);

    (* ramstyle = "logic" *) reg [7:0] mem [0:MEM_BYTES-1];

    integer i;
    initial begin
        for (i = 0; i < MEM_BYTES; i = i + 1)
            mem[i] = 8'h00;
        $readmemh(ARCHIVO, mem);
    end

    wire valida = (dir[1:0] == 2'b00) && (dir < MEM_BYTES);

    assign byte0 = valida ? mem[dir]     : 8'h00;
    assign byte1 = valida ? mem[dir + 1] : 8'h00;
    assign byte2 = valida ? mem[dir + 2] : 8'h00;
    assign byte3 = valida ? mem[dir + 3] : 8'h00;

    assign instr = {byte0, byte1, byte2, byte3};

endmodule
