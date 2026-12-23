// Turns every sample back by the CFO spin, so the signal holds still.
// Same as remove_step in model/model_classifier_fixed.py.
module cfo_remove (
    input  wire               clk,
    input  wire               start,     // 1 for one tick, while ready is 1, before each signal
    input  wire signed [31:0] step,      // spin per sample from cfo_estimate; 2^32 = one turn
    input  wire signed [15:0] i_in,
    input  wire signed [15:0] q_in,
    input  wire               valid,     // 1 = there is a sample for us
    output wire               ready,     // 1 = we are free
    output wire signed [15:0] i_out,
    output wire signed [15:0] q_out,
    output wire               done       // 1 for one tick when the turned sample is ready
);
    reg [31:0] phase = 0;                // how far the signal has spun so far

    wire        sample_taken = valid && ready && !start;
    wire [15:0] turn_back    = -phase[31:16];    // cordic_rotate uses 16-bit angles

    always @(posedge clk) begin
        if (start)
            phase <= 0;                  // new signal: no spin yet
        else if (sample_taken)
            phase <= phase + step;       // get ready for the next sample
    end

    cordic_rotate turner (.clk(clk), .i_in(i_in), .q_in(q_in), .angle_in(turn_back),
                          .valid(sample_taken), .ready(ready),
                          .i_out(i_out), .q_out(q_out), .done(done));
endmodule
