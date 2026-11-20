module ROM_INSTRUCCIONES(
    input  [3:0] direccion,
    output [22:0] instruccion
);
    reg [22:0] mem [0:15];

    assign instruccion = mem[direccion];

    initial begin
        $readmemb("mem_instrucciones.txt", mem);
    end
endmodule
