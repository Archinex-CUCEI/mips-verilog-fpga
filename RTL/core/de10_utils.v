// Utilidades para la DE10-Lite: decodificador de 7 segmentos, antirrebote y generador de ticks.

// Hex -> 7 segmentos {g,f,e,d,c,b,a}, activo en bajo
module hex7seg (
    input      [3:0] d,
    output reg [6:0] seg
);
    always @(*) begin
        case (d)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            4'hF: seg = 7'b0001110;
        endcase
    end
endmodule

// Antirrebote + sincronizador + pulso de un ciclo al presionar (boton activo en bajo)
module debounce_pulse #(
    parameter CNT_MAX = 1_000_000          // 20 ms a 50 MHz
)(
    input  clk,
    input  rst,
    input  btn_n,
    output pulse
);
    reg [1:0]  sync;
    reg        stable, stable_d;
    reg [20:0] cnt;
    wire       btn = ~sync[1];

    always @(posedge clk) begin
        if (rst) begin
            sync     <= 2'b00;
            stable   <= 1'b0;
            stable_d <= 1'b0;
            cnt      <= 21'd0;
        end else begin
            sync     <= {sync[0], btn_n};
            stable_d <= stable;
            if (btn == stable) cnt <= 21'd0;
            else if (cnt == CNT_MAX) begin
                stable <= btn;
                cnt    <= 21'd0;
            end else cnt <= cnt + 21'd1;
        end
    end

    assign pulse = stable & ~stable_d;
endmodule

// Ticks de reloj lento: sel 00 = 1 Hz | 01 = 4 Hz | 10 = 16 Hz | 11 = cada ciclo (50 MHz)
module tick_gen (
    input      clk,
    input      rst,
    input      [1:0] sel,
    output reg tick
);
    reg [25:0] cnt;
    reg [25:0] lim;

    always @(*) begin
        case (sel)
            2'b00: lim = 26'd49_999_999;
            2'b01: lim = 26'd12_499_999;
            2'b10: lim = 26'd3_124_999;
            default: lim = 26'd0;
        endcase
    end

    always @(posedge clk) begin
        if (rst) begin
            cnt  <= 26'd0;
            tick <= 1'b0;
        end else if (cnt >= lim) begin
            cnt  <= 26'd0;
            tick <= 1'b1;
        end else begin
            cnt  <= cnt + 26'd1;
            tick <= 1'b0;
        end
    end
endmodule
