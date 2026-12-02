module sine_reader(
    input clk,
    input reset,
    input [19:0] step_size,
    input generate_next,
    input [2:0] metadata, // metadata is a one-hot value that represents the instrument being played
    output sample_ready,
    output wire [15:0] sample
);

    // states for multiple step sizes
    localparam SWIDTH = 22;
    wire [SWIDTH - 1:0] addr_0, addr_1, addr_2, addr_3, addr_4;
    wire [19:0] step_1, step_2, step_3, step_4;

    assign step_1 = step_size * 2;
    assign step_2 = step_size * 3;
    assign step_3 = step_size * 4;
    assign step_4 = step_size * 5;

    // step size flip flops
    // first is the fundemental note, untouched
    dffre #(.WIDTH(SWIDTH)) harm_step_0 (
        .clk(clk),
        .r(reset),
        .en(generate_next),
        .d(addr_0 + step_size),
        .q(addr_0)
    );
    
    dffre #(.WIDTH(SWIDTH)) harm_step_1 (
        .clk(clk),
        .r(reset),
        .en(generate_next),
        .d(addr_0 + step_1),
        .q(addr_1)
    );

    dffre #(.WIDTH(SWIDTH)) harm_step_2 (
        .clk(clk),
        .r(reset),
        .en(generate_next),
        .d(addr_0 + step_2),
        .q(addr_2)
    );
    
    dffre #(.WIDTH(SWIDTH)) harm_step_3 (
        .clk(clk),
        .r(reset),
        .en(generate_next),
        .d(addr_0 + step_3),
        .q(addr_3)
    );
    
    dffre #(.WIDTH(SWIDTH)) harm_step_4 (
        .clk(clk),
        .r(reset),
        .en(generate_next),
        .d(addr_0 + step_4),
        .q(addr_4)
    );


    // multiple sine roms to get the multiple sample frequencies
    wire [9:0] sine_rom_addr_0 = addr_0[20] ? ~addr_0[19:10] : addr_0[19:10];
    wire [9:0] sine_rom_addr_1 = addr_1[20] ? ~addr_1[19:10] : addr_1[19:10];
    wire [9:0] sine_rom_addr_2 = addr_2[20] ? ~addr_2[19:10] : addr_2[19:10];
    wire [9:0] sine_rom_addr_3 = addr_3[20] ? ~addr_3[19:10] : addr_3[19:10];
    wire [9:0] sine_rom_addr_4 = addr_4[20] ? ~addr_4[19:10] : addr_4[19:10];
    
    
    wire [15:0] sine_rom_out_0, sine_rom_out_1, sine_rom_out_2, sine_rom_out_3, sine_rom_out_4;
    
    
    sine_rom sineRom_0 (
        .clk(clk),
        .addr(sine_rom_addr_0),
        .dout(sine_rom_out_0)
    );
    
    sine_rom sineRom_1 (
        .clk(clk),
        .addr(sine_rom_addr_1),
        .dout(sine_rom_out_1)
    );
    
    sine_rom sineRom_2 (
        .clk(clk),
        .addr(sine_rom_addr_2),
        .dout(sine_rom_out_2)
    );
    
    sine_rom sineRom_3 (
        .clk(clk),
        .addr(sine_rom_addr_3),
        .dout(sine_rom_out_3)
    );
    
    sine_rom sineRom_4 (
        .clk(clk),
        .addr(sine_rom_addr_4),
        .dout(sine_rom_out_4)
    );
    

    // metadata encoder that gives the address
    wire [3:0] harm_addr;
    metadata_encoder meta_enc (.metadata(metadata), .starting_point(harm_addr));

    // harmonic multiple coefficient values
    // recieve all 4 values in one clock cycle
    wire [7:0] harm_1, harm_2, harm_3, harm_4; 
    harmonic_rom har_rom(
        .clk(clk),
        .addr(harm_addr),
        .dout_1(harm_1),
        .dout_2(harm_2),
        .dout_3(harm_3),
        .dout_4(harm_4)
    );

    // new step sizes calculated
    // first multiply the harm values, place in a wire that has the combined bit sizes
    wire [27:0] prod_1, prod_2, prod_3, prod_4;
    wire[15:0] harm_samp_1, harm_samp_2, harm_samp_3, harm_samp_4; 
    
    assign prod_1 = sine_rom_out_1 * harm_1;
    assign prod_2 = sine_rom_out_2 * harm_2;
    assign prod_3 = sine_rom_out_3 * harm_3;
    assign prod_4 = sine_rom_out_4 * harm_4; 
    
    // bit shift by 8 to get the final step size (this is like dividing by 256, completing the ratio)
    assign harm_samp_1 = prod_1 >>> 8;   // 8 LSBs are thrown out, the assignment operator removes the 8 MSBs
    assign harm_samp_2 = prod_2 >>> 8;
    assign harm_samp_3 = prod_3 >>> 8;
    assign harm_samp_4 = prod_4 >>> 8;   
    
    
    wire [15:0] sample_0, sample_1, sample_2, sample_3, sample_4;
    
    // Process samples based on quadrant
    assign sample_0 = addr_0[21] ? -sine_rom_out_0 : sine_rom_out_0;
    assign sample_1 = addr_1[21] ? -harm_samp_1 : harm_samp_1;
    assign sample_2 = addr_2[21] ? -harm_samp_2 : harm_samp_2;
    assign sample_3 = addr_3[21] ? -harm_samp_3 : harm_samp_3;
    assign sample_4 = addr_4[21] ? -harm_samp_4 : harm_samp_4;


    // Sum the samples together, saturate as precaution (1 MSB for overflow)
    wire [16:0] summed_sample;
    assign summed_sample = sample_0 + sample_1 + sample_2 + sample_3 + sample_4;
    
    assign sample = (summed_sample[16]) ? 16'hFFFF : summed_sample[15:0]; 
    
    
    // Added additional flip flop to take into account harmonic rom cycle
    wire almost_ready;
    dff #(.WIDTH(1)) ready_1 (
        .clk(clk),
        .d(generate_next),
        .q(almost_ready)
    );
    wire super_close;
    dff #(.WIDTH(1)) ready_2 (
        .clk(clk),
        .d(almost_ready),
        .q(super_close)
    );
    dff #(.WIDTH(1)) ready_3 (
        .clk(clk),
        .d(super_close),
        .q(sample_ready)
    );

endmodule
