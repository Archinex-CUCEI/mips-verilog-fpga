module debounce (
    input clk,          // Reloj de 50 MHz
    input btn_in,       // Señal ruidosa del botón físico
    output reg btn_out  // Señal limpia y filtrada
);

    reg [19:0] counter = 0; // 1,000,000 ciclos a 50MHz = 20 ms
    reg reg0, reg1;

    always @(posedge clk) begin
        // Doble registro para sincronización y evitar metaestabilidad
        reg0 <= btn_in;
        reg1 <= reg0;

        if (reg1 != btn_out) begin
            if (counter == 1000000) begin
                counter <= 0;
                btn_out <= reg1; // Actualiza la salida cuando pasa el tiempo de rebote
            end else begin
                counter <= counter + 1;
            end
        end else begin
            counter <= 0;
        end
    end

endmodule