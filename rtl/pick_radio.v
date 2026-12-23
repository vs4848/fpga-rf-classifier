// Compares the measured spin and shift with the five known radios and picks the closest.
// Checks one radio per tick. Same as pick in model/model_classifier_fixed.py.
module pick_radio (
    input  wire               clk,
    input  wire               start,     // 1 for one tick when the measurements are ready
    input  wire signed [31:0] step,      // measured spin; hold all three until done
    input  wire signed [15:0] dc_i,      // measured shift
    input  wire signed [15:0] dc_q,
    output reg         [2:0]  best_radio,    // 0 = A, 1 = B, ... 4 = E
    output reg         [19:0] best_distance, // how far away that radio was
    output reg                done       // 1 for one tick when the answer is ready
);
    reg [2:0] n    = 0;                  // the radio being checked
    reg       busy = 0;

    // The known radios, from radio_constants(1_000_000) in the Python model.
    wire signed [31:0] known_step =
        n == 0 ? 32'sd4294967 :       // A
        n == 1 ? 32'sd7730941 :       // B
        n == 2 ? -32'sd16750372 :     // C
        n == 3 ? 32'sd9448928 :       // D
                 32'sd7730941;        // E
    wire signed [15:0] known_i =
        n == 0 ? 16'sd328 :           // A
        n == 1 ? 16'sd246 :           // B
        n == 2 ? 16'sd672 :           // C
        n == 3 ? -16'sd672 :          // D
                 16'sd213;            // E
    wire signed [15:0] known_q =
        n == 0 ? -16'sd164 :          // A
        n == 1 ? -16'sd705 :          // B
        n == 2 ? -16'sd475 :          // C
        n == 3 ? -16'sd131 :          // D
                 16'sd737;            // E

    // Differences, one bit wider than their inputs so they cannot overflow.
    wire signed [32:0] step_diff = step - known_step;
    wire signed [16:0] i_diff    = dc_i - known_i;
    wire signed [16:0] q_diff    = dc_q - known_q;

    // Ignore the minus signs.
    wire [32:0] step_size = step_diff < 0 ? -step_diff : step_diff;
    wire [16:0] i_size    = i_diff    < 0 ? -i_diff    : i_diff;
    wire [16:0] q_size    = q_diff    < 0 ? -q_diff    : q_diff;

    // The shift by 14 puts the spin on the same scale as the DC offset.
    wire [19:0] distance = (step_size >> 14) + i_size + q_size;

    initial begin
        best_radio    = 0;
        best_distance = 0;
        done          = 0;
    end

    always @(posedge clk) begin
        done <= 0;

        if (start) begin
            busy          <= 1;
            n             <= 0;
            best_distance <= 20'hFFFFF;          // farther than any real answer
        end
        else if (busy) begin
            if (distance < best_distance) begin  // closest so far
                best_distance <= distance;
                best_radio    <= n;
            end

            n <= n + 1;
            if (n == 4) begin                    // that was the last radio
                busy <= 0;
                done <= 1;
            end
        end
    end
endmodule
