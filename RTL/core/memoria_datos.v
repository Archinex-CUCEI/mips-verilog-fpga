// memoria_datos.v  -  RAM de datos (palabras de 32 bits) con validacion
// - Solo lw/sw por palabra: la direccion debe ser multiplo de 4 y estar en
//   0 .. RAM_BYTES-1. Cualquier otra direccion (con lectura o escritura
//   activa) sube "falla" y NO escribe nada.
// - La lectura es sincrona: el dato queda en mdr (el registro MDR del procesador).
// - Todo avanza solo con en. La RAM inicia en 0 o con el archivo de palabras
//   (un hexadecimal de 32 bits por linea) si INIT_FILE no esta vacio.
// - La zona de E/S mapeada (0x4000...) se agrega en el decodificador de direcciones.
module memoria_datos #(
    parameter RAM_BYTES = 4096,
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    input  wire        re,          // MemRead
    input  wire        we,          // MemWrite
    output reg  [31:0] mdr,
    output wire        falla
);
    localparam PALABRAS = RAM_BYTES / 4;
    localparam AW       = $clog2(PALABRAS);

    reg [31:0] ram [0:PALABRAS-1];

    integer i;
    initial begin
        for (i = 0; i < PALABRAS; i = i + 1)
            ram[i] = 32'd0;
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, ram);
        mdr = 32'd0;
    end

    wire valida = (addr[1:0] == 2'b00) && (addr < RAM_BYTES);
    assign falla = (re || we) && !valida;

    always @(posedge clk) begin
        if (en && valida) begin
            if (we) ram[addr[2 +: AW]] <= wdata;
            if (re) mdr <= ram[addr[2 +: AW]];
        end
    end
endmodule
