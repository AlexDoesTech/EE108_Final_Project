module harmonic_rom(
    input clk,
    input [3:0] addr,
    output reg [7:0] dout_1,
    output reg [7:0] dout_2,
    output reg [7:0] dout_3,
    output reg [7:0] dout_4
    
);
  
    wire [7:0] memory [3:0];  
    
    always @(posedge clk) begin
        dout_1 = memory[addr];
        dout_2 = memory[addr + 8'd1];
        dout_3 = memory[addr + 8'd2];
        dout_4 = memory[addr + 8'd3];
    end
    
    // Piano Harmonics
    assign memory[    0 ] = 16'd166;
    assign memory[    1 ] = 16'd90;
    assign memory[    2 ] = 16'd51;
    assign memory[    3 ] = 16'd31;
    
    // Other Instrument
    assign memory[    4 ] = 16'd20;
    assign memory[    5 ] = 16'd10;
    assign memory[    6 ] = 16'd5;
    assign memory[    7 ] = 16'd3;
    
    // Other Instrument
    assign memory[    8 ] = 16'd20;
    assign memory[    9 ] = 16'd10;
    assign memory[   10 ] = 16'd5;
    assign memory[   11 ] = 16'd3;
    
endmodule
