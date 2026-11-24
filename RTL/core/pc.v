// pc.v  -  Registro PC con validacion de fetch
// - Reset a 0. Avanza solo si en = 1 y pc_we = 1 (pc_we = 1 fijo en monociclo).
// - Si el PC actual es invalido (no multiplo de 4 o fuera de la memoria de
//   instrucciones), falla_fetch = 1 y el PC se congela hasta el reset: el
//   procesador se detiene de forma visible y no ejecuta nada mas.
module registro_pc #(
    parameter [31:0] MEM_BYTES = 32'd4096   // tamano de la memoria de instrucciones
) (
    input  wire        clk,
    input  wire        rst,        // reset sincrono, activo en alto
    input  wire        en,         // habilitador global
    input  wire        pc_we,      // permite actualizar el PC
    input  wire [31:0] pc_next,
    output reg  [31:0] pc,
    output wire        falla_fetch
);

    assign falla_fetch = (pc[1:0] != 2'b00) || (pc >= MEM_BYTES);

    always @(posedge clk) begin
        if (rst)
            pc <= 32'd0;
        else if (en && pc_we && !falla_fetch)
            pc <= pc_next;
    end

endmodule
