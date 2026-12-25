// Compares the measured spin and shift with the known radios and picks the closest.
// Checks one radio per tick. Same as pick in model/model_classifier_fixed.py.
module pick_radio #(
    parameter NUM_RADIOS = 5             // how many of the 30 radios below to check
) (
    input  wire               clk,
    input  wire               start,     // 1 for one tick when the measurements are ready
    input  wire signed [31:0] step,      // measured spin; hold all three until done
    input  wire signed [15:0] dc_i,      // measured shift
    input  wire signed [15:0] dc_q,
    output reg         [4:0]  best_radio,    // 0 = A, 1 = B, ...
    output reg         [19:0] best_distance, // how far away that radio was
    output reg                done       // 1 for one tick when the answer is ready
);
    reg [4:0] n    = 0;                  // the radio being checked
    reg       busy = 0;

    // The known radios, from radio_constants(1_000_000, radios=ALL_RADIOS) in the Python model.
    wire signed [31:0] known_step =
        n == 0 ? 32'sd4294967 :   // A
        n == 1 ? 32'sd7730941 :   // B
        n == 2 ? -32'sd16750372 : // C
        n == 3 ? 32'sd9448928 :   // D
        n == 4 ? 32'sd7730941 :   // E
        n == 5 ? 32'sd16707423 :  // F
        n == 6 ? 32'sd17179869 :  // G
        n == 7 ? -32'sd8117488 :  // H
        n == 8 ? -32'sd9491878 :  // I
        n == 9 ? -32'sd2748779 :  // J
        n == 10 ? 32'sd14774687 :  // K
        n == 11 ? -32'sd343597 :   // L
        n == 12 ? 32'sd15032386 :  // M
        n == 13 ? 32'sd13314399 :  // N
        n == 14 ? 32'sd11682311 :  // O
        n == 15 ? 32'sd15418933 :  // P
        n == 16 ? -32'sd6227703 :  // Q
        n == 17 ? 32'sd14001593 :  // R
        n == 18 ? -32'sd4252018 :  // S
        n == 19 ? -32'sd15762530 : // T
        n == 20 ? -32'sd644245 :   // U
        n == 21 ? 32'sd2405182 :   // V
        n == 22 ? -32'sd8375186 :  // W
        n == 23 ? -32'sd4123169 :  // X
        n == 24 ? -32'sd6485401 :  // Y
        n == 25 ? -32'sd16664473 : // Z
        n == 26 ? -32'sd12240657 : // a
        n == 27 ? 32'sd6356552 :   // b
        n == 28 ? -32'sd5497558 :  // c
                 -32'sd13443248;  // d
    wire signed [15:0] known_i =
        n == 0 ? 16'sd328 :       // A
        n == 1 ? 16'sd246 :       // B
        n == 2 ? 16'sd672 :       // C
        n == 3 ? -16'sd672 :      // D
        n == 4 ? 16'sd213 :       // E
        n == 5 ? 16'sd344 :       // F
        n == 6 ? 16'sd262 :       // G
        n == 7 ? 16'sd311 :       // H
        n == 8 ? 16'sd557 :       // I
        n == 9 ? -16'sd393 :      // J
        n == 10 ? -16'sd213 :      // K
        n == 11 ? 16'sd541 :       // L
        n == 12 ? -16'sd524 :      // M
        n == 13 ? -16'sd311 :      // N
        n == 14 ? -16'sd672 :      // O
        n == 15 ? 16'sd0 :         // P
        n == 16 ? -16'sd279 :      // Q
        n == 17 ? -16'sd82 :       // R
        n == 18 ? -16'sd573 :      // S
        n == 19 ? 16'sd360 :       // T
        n == 20 ? -16'sd508 :      // U
        n == 21 ? -16'sd639 :      // V
        n == 22 ? 16'sd131 :       // W
        n == 23 ? -16'sd246 :      // X
        n == 24 ? 16'sd295 :       // Y
        n == 25 ? 16'sd573 :       // Z
        n == 26 ? -16'sd164 :      // a
        n == 27 ? -16'sd246 :      // b
        n == 28 ? 16'sd147 :       // c
                 16'sd524;        // d
    wire signed [15:0] known_q =
        n == 0 ? -16'sd164 :      // A
        n == 1 ? -16'sd705 :      // B
        n == 2 ? -16'sd475 :      // C
        n == 3 ? -16'sd131 :      // D
        n == 4 ? 16'sd737 :       // E
        n == 5 ? -16'sd508 :      // F
        n == 6 ? 16'sd524 :       // G
        n == 7 ? -16'sd328 :      // H
        n == 8 ? 16'sd442 :       // I
        n == 9 ? -16'sd66 :       // J
        n == 10 ? 16'sd98 :        // K
        n == 11 ? 16'sd737 :       // L
        n == 12 ? -16'sd492 :      // M
        n == 13 ? 16'sd0 :         // N
        n == 14 ? -16'sd49 :       // O
        n == 15 ? -16'sd475 :      // P
        n == 16 ? 16'sd475 :       // Q
        n == 17 ? -16'sd623 :      // R
        n == 18 ? -16'sd16 :       // S
        n == 19 ? -16'sd311 :      // T
        n == 20 ? 16'sd0 :         // U
        n == 21 ? 16'sd508 :       // V
        n == 22 ? 16'sd279 :       // W
        n == 23 ? 16'sd213 :       // X
        n == 24 ? 16'sd147 :       // Y
        n == 25 ? 16'sd573 :       // Z
        n == 26 ? 16'sd33 :        // a
        n == 27 ? 16'sd606 :       // b
        n == 28 ? 16'sd295 :       // c
                 16'sd344;        // d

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
            if (n == NUM_RADIOS - 1) begin       // that was the last radio
                busy <= 0;
                done <= 1;
            end
        end
    end
endmodule
