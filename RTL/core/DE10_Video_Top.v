// DE10_Video_Top.v - Procesador MIPS multiciclo + Framebuffer VGA 32x32 en DE10-Lite
//
// CONTROLES
//   KEY[0]    Reset (activo en bajo)
//   KEY[1]    Paso (activo en bajo, con antirrebote)
//   SW[0]     0 = paso manual | 1 = ejecucion continua
//   SW[1]     (paso manual) 0 = un paso = una ETAPA | 1 = un paso = una INSTRUCCION
//   SW[3:2]   (continuo) velocidad: 00 = 1 Hz | 01 = 4 Hz | 10 = 16 Hz | 11 = 50 MHz
//   SW[7]     1 = marco blanco de 1 px en el borde 640x480
//   SW[9:8]   dato en HEX3..HEX0: 00 = PC | 01 = IR[31:16] | 10 = IR[15:0] | 11 = ALUOut
module DE10_Video_Top #(
    parameter ROM_BYTES = 4096,
    parameter INIT_FILE = "programa.hex",
    parameter DEB_MAX   = 1_000_000
)(
    input  wire       MAX10_CLK1_50,
    input  wire [1:0] KEY,
    input  wire [9:0] SW,
    output wire [9:0] LEDR,
    output wire [7:0] HEX0,
    output wire [7:0] HEX1,
    output wire [7:0] HEX2,
    output wire [7:0] HEX3,
    output wire [7:0] HEX4,
    output wire [7:0] HEX5,
    output wire [3:0] VGA_R,
    output wire [3:0] VGA_G,
    output wire [3:0] VGA_B,
    output reg        VGA_HS,
    output reg        VGA_VS
);
    wire clk = MAX10_CLK1_50;

    // Reset sincronizado
    reg [1:0] rst_sync = 2'b11;
    always @(posedge clk) rst_sync <= {rst_sync[0], ~KEY[0]};
    wire rst = rst_sync[1];

    // Controles de ejecucion
    wire       sw_run  = SW[0];
    wire       sw_inst = SW[1];
    wire [1:0] speed   = SW[3:2];
    wire       sw_bord = SW[7];
    wire [1:0] dsel    = SW[9:8];

    wire press, tick;
    debounce_pulse #(.CNT_MAX(DEB_MAX)) u_deb (.clk(clk), .rst(rst), .btn_n(KEY[1]), .pulse(press));
    tick_gen u_tick (.clk(clk), .rst(rst), .sel(speed), .tick(tick));

    wire [31:0] dbg_pc, dbg_pc_ir, dbg_ir, dbg_A, dbg_B, dbg_aluout, dbg_mdr;
    wire [3:0]  state;
    wire        halt;
    wire [2:0]  fault_code;

    reg  stepping;
    wire do_stage      = ~sw_run & ~sw_inst & press;
    wire do_inst_start = ~sw_run &  sw_inst & press;
    wire en = sw_run ? tick
                     : (do_stage | do_inst_start | (stepping & (state != 4'd0) & ~halt));

    always @(posedge clk) begin
        if (rst || sw_run)                            stepping <= 1'b0;
        else if (do_inst_start && !halt)              stepping <= 1'b1;
        else if (stepping && (state == 4'd0 || halt)) stepping <= 1'b0;
    end

    // Bus hacia el framebuffer VGA
    wire        fb_we;
    wire [9:0]  fb_addr;
    wire [11:0] fb_wdata;

    MIPS_Top #(.ROM_BYTES(ROM_BYTES), .INIT_FILE(INIT_FILE)) u_mips (
        .clk(clk), .rst(rst), .en(en),
        .fb_we(fb_we), .fb_addr(fb_addr), .fb_wdata(fb_wdata),
        .dbg_pc(dbg_pc), .dbg_pc_ir(dbg_pc_ir), .dbg_ir(dbg_ir),
        .dbg_state(state), .dbg_A(dbg_A), .dbg_B(dbg_B), .dbg_aluout(dbg_aluout),
        .dbg_mdr(dbg_mdr),
        .dbg_reg_addr(5'd0), .dbg_reg_data(),
        .fault_code(fault_code), .halt(halt)
    );

    // Sincronia y framebuffer VGA
    wire       hs, vs, visible, pix_tick, frame_tick;
    wire [9:0] vx, vy;

    vga_sync u_sync (
        .clk(clk), .rst(rst),
        .hs(hs), .vs(vs), .visible(visible),
        .x(vx), .y(vy), .pix_tick(pix_tick), .frame_tick(frame_tick)
    );

    vga_framebuffer u_fb (
        .clk(clk), .rst(rst),
        .we(fb_we), .wr_idx(fb_addr), .wr_data(fb_wdata),
        .px_x(vx), .px_y(vy), .visible(visible),
        .pix_tick(pix_tick), .border_en(sw_bord),
        .vga_r(VGA_R), .vga_g(VGA_G), .vga_b(VGA_B)
    );

    // Sincronias alineadas con la salida registrada de color
    always @(posedge clk) begin
        if (rst) begin
            VGA_HS <= 1'b1;
            VGA_VS <= 1'b1;
        end else if (pix_tick) begin
            VGA_HS <= hs;
            VGA_VS <= vs;
        end
    end

    // Displays 7 segmentos
    reg [15:0] disp16;
    always @(*) begin
        case (dsel)
            2'b00:   disp16 = dbg_pc[15:0];
            2'b01:   disp16 = dbg_ir[31:16];
            2'b10:   disp16 = dbg_ir[15:0];
            default: disp16 = dbg_aluout[15:0];
        endcase
    end

    wire [6:0] s0, s1, s2, s3, s4, s5;
    hex7seg d0 (.d(disp16[3:0]),       .seg(s0));
    hex7seg d1 (.d(disp16[7:4]),       .seg(s1));
    hex7seg d2 (.d(disp16[11:8]),      .seg(s2));
    hex7seg d3 (.d(disp16[15:12]),     .seg(s3));
    hex7seg d4 (.d(state),             .seg(s4));
    hex7seg d5 (.d({1'b0, fault_code}),.seg(s5));

    assign HEX0 = {1'b1, s0};
    assign HEX1 = {1'b1, s1};
    assign HEX2 = {1'b1, s2};
    assign HEX3 = {1'b1, s3};
    assign HEX4 = {1'b1, s4};
    assign HEX5 = {~halt, s5};

    // LEDs
    reg [21:0] stretch;
    always @(posedge clk) begin
        if (rst)                   stretch <= 22'd0;
        else if (en)               stretch <= {22{1'b1}};
        else if (stretch != 22'd0) stretch <= stretch - 22'd1;
    end

    assign LEDR[3:0] = state;
    assign LEDR[4]   = stepping;
    assign LEDR[5]   = (stretch != 22'd0);
    assign LEDR[6]   = sw_run;
    assign LEDR[8:7] = fault_code[1:0];
    assign LEDR[9]   = halt;
endmodule
