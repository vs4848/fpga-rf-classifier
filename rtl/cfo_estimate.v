// Measures the CFO spin of one signal. The answer is the phase step per sample,
// where 2^32 is one full turn. Same as estimate_step in model/model_classifier_fixed.py.
module cfo_estimate (
    input  wire               clk,
    input  wire               start,     // 1 for one tick, while ready is 1, before each signal
    input  wire signed [15:0] i_in,
    input  wire signed [15:0] q_in,
    input  wire               valid,     // 1 = there is a sample for us
    output wire               ready,     // 1 = we are free
    output wire signed [31:0] step,
    output reg                done       // 1 for one tick when step is ready
);
    localparam GAP   = 8;                // samples between the two phases we compare
    localparam PAIRS = 2048;             // comparisons to add up

    wire signed [15:0] angle;
    wire               angle_ready;      // 1 for one tick when a new angle arrives

    cordic_angle finder (.clk(clk), .i_in(i_in), .q_in(q_in), .valid(valid),
                         .ready(ready), .angle(angle), .done(angle_ready));

    reg signed [15:0] old [0:GAP-1];     // the last 8 phases; old[0] is the newest
    reg signed [31:0] total = 0;
    reg        [11:0] count = 0;         // samples seen in this signal

    wire signed [15:0] phase4 = angle <<< 2;        // times 4 removes the QPSK data
    wire signed [15:0] diff   = phase4 - old[7];    // spin over 8 samples; 16 bits wrap for free

    // 2048 pairs, 8 samples and the times 4 multiply to 2^16, which is also the number
    // of steps in one angle unit. They cancel, so the sum is the answer with no divide.
    assign step = total;

    integer n;
    initial begin
        done = 0;
        for (n = 0; n < GAP; n = n + 1) old[n] = 0;
    end

    always @(posedge clk) begin
        done <= 0;

        if (start) begin
            total <= 0;
            count <= 0;
        end
        else if (angle_ready && count < GAP + PAIRS) begin
            if (count >= GAP)                       // the first 8 samples only fill the slots
                total <= total + diff;

            old[0] <= phase4;                       // slide everything down one slot
            for (n = 1; n < GAP; n = n + 1)
                old[n] <= old[n-1];

            count <= count + 1;
            if (count == GAP + PAIRS - 1)
                done <= 1;
        end
    end
endmodule
