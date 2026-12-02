
// ----------------------------------------------
// Outputs ROM Starting Point
// ----------------------------------------------


module metadata_encoder(
    input [2:0] metadata,
    output [3:0] starting_point
);

reg [3:0] start;

always @(*) begin
    case (metadata)
        3'b001: start = 4'd0; // Piano
        3'b010: start = 4'd4; // other
        3'b100: start = 4'd8; // other
        
        default: start = 4'd0; // default to piano
    endcase
end

assign starting_point = start;

endmodule
