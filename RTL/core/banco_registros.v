// banco_registros.v  -  32 registros de 32 bits
// - Dos puertos de lectura combinacionales (rs y rt) y uno de escritura sincrona.
// - Los 32 registros valen 0 al hacer reset. No hay precarga.
// - $zero (registro 0) siempre vale 0: se ignora cualquier escritura a el.
// - Solo escribe si we = 1 y en = 1 (en es el habilitador global del procesador).
// - Puerto de depuracion (dbg_addr / dbg_data) para ver cualquier registro en
//   los displays sin afectar al procesador.
module banco_registros (
    input  wire        clk,
    input  wire        rst,        // reset sincrono, activo en alto
    input  wire        en,         // habilitador global
    input  wire        we,         // RegWrite
    input  wire [4:0]  ra1,        // numero de registro rs
    input  wire [4:0]  ra2,        // numero de registro rt
    input  wire [4:0]  wa,         // registro destino
    input  wire [31:0] wd,         // dato a escribir
    output wire [31:0] rd1,
    output wire [31:0] rd2,
    input  wire [4:0]  dbg_addr,
    output wire [31:0] dbg_data
);

    reg [31:0] regs [0:31];
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'd0;
        end else if (en && we && (wa != 5'd0)) begin
            regs[wa] <= wd;
        end
    end

    // Lectura combinacional; el registro 0 siempre da 0
    assign rd1      = (ra1      == 5'd0) ? 32'd0 : regs[ra1];
    assign rd2      = (ra2      == 5'd0) ? 32'd0 : regs[ra2];
    assign dbg_data = (dbg_addr == 5'd0) ? 32'd0 : regs[dbg_addr];

endmodule
