// The whole classifier: 2400 samples in, one radio out.
// Records the samples while stage 1 measures the spin, then plays them back
// through stages 2 and 3, then stage 4 picks the radio.
module classifier #(
    parameter NUM_RADIOS = 5
) (
    input  wire               clk,
    input  wire               restart,   // 1 for one tick: forget a half-received signal
    input  wire signed [15:0] i_in,
    input  wire signed [15:0] q_in,
    input  wire               valid,     // 1 = there is a sample for us
    output wire               ready,     // 1 = we can take it
    output wire               partial,   // 1 = part of a signal has arrived
    output wire        [4:0]  radio,     // 0 = A, 1 = B, ...
    output wire signed [31:0] step,      // measured spin
    output wire signed [15:0] dc_i,      // measured shift
    output wire signed [15:0] dc_q,
    output wire               done       // 1 for one tick when the answer is ready
);
    localparam SAMPLES = 2400;

    localparam RECORD = 0, PREPARE = 1, READ = 2, SEND = 3, FINISH = 4, PICK = 5, WAIT = 6, CLEAR = 7;
    reg [2:0]  state    = RECORD;
    reg [11:0] spot     = 0;             // which box of the memory we are using
    reg [11:0] measured = 0;             // samples that have reached stage 3

    // The sample memory: 2400 boxes of 32 bits.
    reg [31:0] memory [0:SAMPLES-1];
    reg [31:0] played;                   // the sample coming out during playback
    wire       sample_taken = valid && ready;
    always @(posedge clk) begin
        if (sample_taken)
            memory[spot] <= {i_in, q_in};
        played <= memory[spot];
    end

    // Stage 1: measure the spin, live, while the samples are being recorded.
    wire estimate_ready;
    wire clear_estimate = (state == CLEAR) || (restart && state == RECORD);
    cfo_estimate stage1 (.clk(clk), .start(clear_estimate), .i_in(i_in), .q_in(q_in), .valid(sample_taken),
                         .ready(estimate_ready), .step(step), .done());

    // Stage 2: undo the spin during playback.
    wire               remove_ready, still_valid;
    wire signed [15:0] i_still, q_still;
    cfo_remove stage2 (.clk(clk), .start(state == PREPARE), .step(step),
                       .i_in(played[31:16]), .q_in(played[15:0]), .valid(state == SEND),
                       .ready(remove_ready), .i_out(i_still), .q_out(q_still), .done(still_valid));

    // Stage 3: measure the shift.
    measure_dc stage3 (.clk(clk), .start(state == PREPARE), .i_in(i_still), .q_in(q_still),
                       .valid(still_valid), .dc_i(dc_i), .dc_q(dc_q));

    // Stage 4: pick the closest radio.
    pick_radio #(.NUM_RADIOS(NUM_RADIOS)) stage4 (.clk(clk), .start(state == PICK), .step(step), .dc_i(dc_i), .dc_q(dc_q),
                       .best_radio(radio), .best_distance(), .done(done));

    assign ready   = (state == RECORD) && estimate_ready && !restart;
    assign partial = (state == RECORD) && (spot != 0);

    always @(posedge clk) begin
        if (still_valid)
            measured <= measured + 1;

        case (state)
            RECORD:
                if (restart)
                    spot <= 0;
                else if (sample_taken) begin
                    if (spot == SAMPLES - 1) begin
                        spot  <= 0;                   // back to box 0 for playback
                        state <= PREPARE;
                    end
                    else
                        spot <= spot + 1;             // the next sample gets the next box
                end
            PREPARE: begin                            // clear stages 2 and 3
                measured <= 0;
                state    <= READ;
            end
            READ:                                     // the memory takes one tick to answer
                state <= SEND;
            SEND:
                if (remove_ready) begin
                    if (spot == SAMPLES - 1)
                        state <= FINISH;
                    else begin
                        spot  <= spot + 1;
                        state <= READ;
                    end
                end
            FINISH:                                   // wait for the last sample to reach stage 3
                if (measured == SAMPLES)
                    state <= PICK;
            PICK:
                state <= WAIT;
            WAIT:
                if (done)
                    state <= CLEAR;
            CLEAR: begin                              // get ready for the next signal
                spot  <= 0;
                state <= RECORD;
            end
        endcase
    end
endmodule
