module RAM (
    input         clk,
    input  [5:0]  DirL,
    input         we,
    input  [31:0] DataIn,
    output [31:0] DataOut
);
    reg [31:0] mem [0:63];
    always @(posedge clk)
        if (we) mem[DirL] <= DataIn;
    assign DataOut = we ? DataIn : mem[DirL];  // write-through
endmodule