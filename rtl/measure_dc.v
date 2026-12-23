// Measures the shift (DC offset): the middle of the 4 QPSK dots.
// Same as measure_dc in model/model_classifier_fixed.py.
// Read dc_i and dc_q after the last sample of the signal.
module measure_dc (
    input  wire               clk,
    input  wire               start,     // 1 for one tick before each signal
    input  wire signed [15:0] i_in,      // samples after the spin is undone
    input  wire signed [15:0] q_in,
    input  wire               valid,     // 1 = there is a sample for us
    output wire signed [15:0] dc_i,
    output wire signed [15:0] dc_q
);
    reg signed [25:0] sum_i = 0;         // room for 1024 samples of 16 bits
    reg signed [25:0] sum_q = 0;
    reg        [8:0]  count [0:3];       // samples taken from each dot, up to 256

    // The two signs say which dot this sample is in.
    wire [1:0] dot = {i_in < 0, q_in < 0};

    assign dc_i = sum_i >>> 10;          // divide by 4 dots x 256 samples = 1024
    assign dc_q = sum_q >>> 10;

    integer n;
    initial for (n = 0; n < 4; n = n + 1) count[n] = 0;

    always @(posedge clk) begin
        if (start) begin
            sum_i <= 0;
            sum_q <= 0;
            for (n = 0; n < 4; n = n + 1) count[n] <= 0;
        end
        else if (valid && count[dot] < 256) begin    // this dot still needs samples
            sum_i      <= sum_i + i_in;
            sum_q      <= sum_q + q_in;
            count[dot] <= count[dot] + 1;
        end
    end
endmodule
