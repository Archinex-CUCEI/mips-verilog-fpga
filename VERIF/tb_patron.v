`timescale 1ns/1ps
module tb_patron;
    reg clk=0, rst=1; always #10 clk=~clk;
    wire [23:0] hx; wire h; wire [11:0] fbd;
    MIPS_Top #(.INIT_FILE("prog_patron.hex")) u (.clk(clk),.rst(rst),.en(1'b1),
      .dbg_pc(),.dbg_pc_ir(),.dbg_ir(),.dbg_state(),.dbg_A(),.dbg_B(),.dbg_aluout(),.dbg_mdr(),
      .dbg_reg_addr(5'd0),.dbg_reg_data(),.fault_code(),.halt(h),
      .sw_in(10'd0),.key_in(2'd0),.cuadros_in(16'd0),.hex_reg(hx),.fb_addr(10'd0),.fb_data(fbd));
    integer i, err=0;
    initial begin
      repeat(3) @(negedge clk); rst=0;
      repeat(60000) @(negedge clk);
      for (i=0;i<1024;i=i+1) if (u.u_dmem.u_fb.mem[i] !== ((i*4)&12'hFFF)) err=err+1;
      if (hx !== 24'h0ACE) err=err+1;
      if (h) err=err+1;
      if (err==0) $display("PASA: patron en el framebuffer"); else $display("FALLA %0d",err);
      $finish;
    end
endmodule
