`timescale 1ns/1ps
// Verifica que vga_fb muestra el framebuffer: cada pixel visible debe tener el
// color de su celda (20 x 15 px), fuera de la zona visible es negro, y el periodo
// de cuadro es 800*525 pixeles (60 Hz).
module tb_vga_fb;
    reg clk = 0; always #10 clk = ~clk;
    reg rst = 1;
    wire [9:0]  fb_addr;
    wire [11:0] fb_data;
    wire [3:0] R, G, B; wire HS, VS, frame_tick;

    framebuffer u_fb (.clk(clk), .en(1'b0), .a_addr(10'd0), .a_we(1'b0), .a_re(1'b0),
                      .a_wdata(12'd0), .a_rdata(), .b_addr(fb_addr), .b_rdata(fb_data));
    vga_fb dut (.clk(clk), .rst(rst), .fb_addr(fb_addr), .fb_data(fb_data),
                .VGA_R(R), .VGA_G(G), .VGA_B(B), .VGA_HS(HS), .VGA_VS(VS), .frame_tick(frame_tick));

    integer i, errores = 0, pix = 0, ticks = 0, frames = 0, last = 0, periodo = 0;
    integer hs_fall = 0, vs_low_lines = 0;
    reg [9:0] px, py; reg pvis = 0; reg phs = 1, pvs = 1;
    reg [11:0] esp;

    initial begin
        #1;
        for (i = 0; i < 1024; i = i + 1) u_fb.mem[i] = (i * 37 + 5) & 12'hFFF;
        repeat (4) @(negedge clk);
        rst = 0;
    end

    always @(posedge clk) begin
        if (!rst && dut.pix_tick) begin
            ticks = ticks + 1;
            if (pvis) begin
                esp = u_fb.mem[(py / 15) * 32 + (px / 20)];
                pix = pix + 1;
                if ({R, G, B} !== esp) begin
                    errores = errores + 1;
                    if (errores < 5) $display("ERROR pixel (%0d,%0d): %h esperado %h", px, py, {R,G,B}, esp);
                end
            end else if (ticks > 3 && {R, G, B} !== 12'd0) begin
                errores = errores + 1;
                if (errores < 5) $display("ERROR: color fuera de la zona visible");
            end
            if (HS === 1'b0 && phs === 1'b1) hs_fall = hs_fall + 1;
            phs <= HS;
            px <= dut.x; py <= dut.y; pvis <= dut.visible;
        end
        if (frame_tick) begin
            if (frames > 0) periodo = ticks - last;     // pixeles por cuadro
            last = ticks; frames = frames + 1;
        end
    end

    initial begin
        #(2 * 20 * 840000 + 500000);
        if (periodo !== 800 * 525) begin errores = errores + 1; $display("ERROR periodo de cuadro = %0d pixeles", periodo); end
        if (pix < 640 * 480) begin errores = errores + 1; $display("ERROR pocos pixeles visibles: %0d", pix); end
        if (hs_fall < 525) begin errores = errores + 1; $display("ERROR pocos pulsos HS: %0d", hs_fall); end
        if (errores == 0) $display("PASA: vga_fb sin errores (%0d pixeles comparados, %0d cuadros)", pix, frames);
        else $display("FALLA: %0d errores", errores);
        $finish;
    end
endmodule
