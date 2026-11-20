module ROM (
	input [5:0]DirL,
	output [31:0]Data
	);

reg [31:0]mem[0:63];

assign Data = mem [DirL];

initial begin
	$readmemb("memrom.txt",mem);
end

endmodule