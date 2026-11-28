// bus_datos.v  -  Decodificador de direcciones de la memoria de datos (lw / sw)
//
//   0x0000 - 0x0FFF  RAM de datos (1024 palabras)           lectura y escritura
//   0x1000 - 0x1FFF  Framebuffer 32 x 32 (palabra y*32+x)    lectura y escritura
//                    color en los 12 bits bajos: 0xRGB (4 bits por canal)
//   0x4004           HEX       (24 bits)                     lectura y escritura
//   0x4008           SW        (10 bits)                     solo lectura
//   0x400C           KEY       (2 bits, 1 = presionado)      solo lectura
//   0x4010           CUADROS   (16 bits, +1 por cuadro VGA)  solo lectura
//
// Cualquier otra direccion, una direccion no multiplo de 4, o una escritura a
// un registro de solo lectura, sube "falla" y no escribe nada.
// La lectura es sincrona: el dato queda en mdr (el registro MDR del procesador).
module bus_datos #(
    parameter RAM_BYTES = 4096,
    parameter INIT_FILE = ""
) (
    input  wire        clk,
    input  wire        rst,
    input  wire        en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    input  wire        re,
    input  wire        we,
    output wire [31:0] mdr,
    output wire        falla,
    // perifericos
    input  wire [9:0]  sw_in,
    input  wire [1:0]  key_in,
    input  wire [15:0] cuadros_in,
    output reg  [23:0] hex_reg,
    // lectura del framebuffer por el VGA
    input  wire [9:0]  fb_addr,
    output wire [11:0] fb_data
);
    wire alineada = (addr[1:0] == 2'b00);
    wire ram_sel  = alineada && (addr < RAM_BYTES);
    wire fb_sel   = alineada && (addr[31:12] == 20'd1);
    wire io_sel   = alineada && (addr[31:5]  == 27'h200);       // 0x4000 - 0x401F
    wire [2:0] io_idx = addr[4:2];

    wire io_rd_ok = io_sel && (io_idx == 3'd1 || io_idx == 3'd2 || io_idx == 3'd3 || io_idx == 3'd4);
    wire io_wr_ok = io_sel && (io_idx == 3'd1);

    wire valida_rd = ram_sel || fb_sel || io_rd_ok;
    wire valida_wr = ram_sel || fb_sel || io_wr_ok;

    assign falla = (re && !valida_rd) || (we && !valida_wr);

    // ---------------- RAM ----------------
    wire [31:0] ram_mdr;
    memoria_datos #(.RAM_BYTES(RAM_BYTES), .INIT_FILE(INIT_FILE)) u_ram (
        .clk(clk), .en(en), .addr(addr), .wdata(wdata),
        .re(re && ram_sel), .we(we && ram_sel),
        .mdr(ram_mdr), .falla()
    );

    // ---------------- Framebuffer ----------------
    wire [11:0] fb_rdata;
    framebuffer u_fb (
        .clk(clk), .en(en),
        .a_addr(addr[11:2]), .a_we(we && fb_sel), .a_re(re && fb_sel), .a_wdata(wdata[11:0]),
        .a_rdata(fb_rdata),
        .b_addr(fb_addr), .b_rdata(fb_data)
    );

    // ---------------- Registros de E/S ----------------
    reg [31:0] io_valor;
    always @(*) begin
        case (io_idx)
            3'd1:    io_valor = {8'd0, hex_reg};
            3'd2:    io_valor = {22'd0, sw_in};
            3'd3:    io_valor = {30'd0, key_in};
            3'd4:    io_valor = {16'd0, cuadros_in};
            default: io_valor = 32'd0;
        endcase
    end

    reg [31:0] io_mdr;
    initial io_mdr = 32'd0;

    always @(posedge clk) begin
        if (rst) begin
            hex_reg <= 24'd0;
        end else if (en && we && io_wr_ok) begin
            hex_reg <= wdata[23:0];
        end
    end

    always @(posedge clk) begin
        if (en && re && io_rd_ok)
            io_mdr <= io_valor;
    end

    // ---------------- Zona de la ultima lectura ----------------
    reg [1:0] zona;     // 0 RAM | 1 framebuffer | 2 E/S
    initial zona = 2'd0;
    always @(posedge clk) begin
        if (en && re) begin
            if (ram_sel)      zona <= 2'd0;
            else if (fb_sel)  zona <= 2'd1;
            else if (io_rd_ok) zona <= 2'd2;
        end
    end

    assign mdr = (zona == 2'd0) ? ram_mdr :
                 (zona == 2'd1) ? {20'd0, fb_rdata} :
                                  io_mdr;
endmodule
