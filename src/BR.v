
module Br (
    input WE,
    input [4:0] AR1,
    input [4:0] AR2,
    input [4:0] AW,
    input [31:0] DW,

    output [31:0] DR1,
    output [31:0] DR2
);

  reg [31:0] banco[0:31];

  initial begin
    $readmemb("DaTa", banco);
  end


  assign DR1 = banco[AR1];
  assign DR2 = banco[AR2];

  always @(*) begin
    if (WE) begin
      banco[AW] = DW;
    end

  end

endmodule
