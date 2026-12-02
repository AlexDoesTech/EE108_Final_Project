module note_player(
    input clk,
    input reset,
    input play_enable,  // When high we play, when low we don't.
    input [5:0] note_to_load,  // The note to play
    input [5:0] duration_to_load,  // The duration of the note to play
    input [2:0] metadata, // Metadata that tells us instrument
    input load_new_note,  // Tells us when we have a new note to load
    output done_with_note,  // When we are done with the note this stays high.
    input beat,  // This is our 1/48th second beat
    input generate_next_sample,  // Tells us when the codec wants a new sample
    output [15:0] sample_out,  // Our sample output
    output new_sample_ready  // Tells the codec when we've got a sample
);

    wire [19:0] step_size;
    wire [5:0] freq_rom_in;

    wire [15:0] sample_out0;

    dffre #(.WIDTH(6)) freq_reg (
        .clk(clk),
        .r(reset),
        .en(load_new_note),
        .d(note_to_load),
        .q(freq_rom_in)
    );

    frequency_rom freq_rom(
        .clk(clk),
        .addr(freq_rom_in),
        .dout(step_size)
    );

    sine_reader sine_read(
        .clk(clk),
        .reset(reset),
        .step_size(step_size),
        .generate_next(play_enable && generate_next_sample),
        .metadata(metadata),
        .sample_ready(new_sample_ready),
        .sample(sample_out0)
    );
    

// ----------------------------------------------
// Counts Note Play Duration
// ----------------------------------------------

    wire [5:0] state, next_state;
    dffre #(.WIDTH(6)) state_reg (
        .clk(clk),
        .r(reset),
        .en((beat || load_new_note) && play_enable),
        .d(next_state),
        .q(state)
    );
    
    // load duration only when load_new_note goes high
    // decrement otherwise and saturate at 0
    assign next_state = load_new_note ? duration_to_load :
                          (state != 6'd0) ? state - 6'd1 :
                           6'd0;
    
    // Signal on the final beat (one beat before to anticipate clock cycle)
    assign done_with_note = (state == 6'b1) && beat && play_enable && ~load_new_note;
    
    // If the given note is finsihed, output 16'd0 so the combined waveform is unaffected
    assign sample_out = (state == 6'b0) ? 16'd0 : sample_out0;

endmodule
