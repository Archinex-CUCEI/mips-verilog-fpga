module clock_div (
    input clk_50M,          // Reloj de entrada de 50 MHz de la DE10-Lite
    input reset,            // Señal de reset
    output reg clk_slow     // Reloj de salida reducido
);

    // Con 25 bits podemos contar hasta más de 33 millones. 
    // Para 50 MHz, dividir a una frecuencia menor ajustable:
    reg [25:0] count = 0;
    parameter MAX_COUNT = 25000000; // Ajusta este valor si quieres que parpadee más rápido o lento

    always @(posedge clk_50M or posedge reset) begin
        if (reset) begin
            count <= 0;
            clk_slow <= 0;
        end else if (count >= MAX_COUNT - 1) begin
            count <= 0;
            clk_slow <= ~clk_slow;
        end else begin
            count <= count + 1;
        end
    end

endmodule