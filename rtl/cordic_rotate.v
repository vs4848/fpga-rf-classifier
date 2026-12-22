// Turns the arrow (i, q) counterclockwise by angle, where 32768 means 180 degrees.
// One CORDIC step per tick: 1 tick to load, 14 steps, 1 tick to undo the gain.
module cordic_rotate (
    input  wire               clk,
    input  wire signed [15:0] i_in,
    input  wire signed [15:0] q_in,
    input  wire signed [15:0] angle_in,
    input  wire               valid,     // 1 = there is an arrow for us
    output wire               ready,     // 1 = we are free
    output reg  signed [15:0] i_out,
    output reg  signed [15:0] q_out,
    output reg                done       // 1 for one tick when the outputs are ready
);
    localparam signed [15:0] INV_GAIN = 19898;   // 1 / 1.647 in Q1.15

    reg signed [17:0] i = 0;             // 18 bits: the arrow grows by 1.647
    reg signed [17:0] q = 0;
    reg signed [15:0] angle = 0;         // how far we still have to turn
    reg        [3:0]  k = 0;             // step number; 14 = undo the gain
    reg               busy = 0;
    wire       [15:0] turn;              // ANGLES[k]

    wire signed [33:0] i_scaled = i * INV_GAIN;
    wire signed [33:0] q_scaled = q * INV_GAIN;

    cordic_table table_i (.k(k), .turn(turn));

    assign ready = !busy;

    initial begin
        i_out = 0;
        q_out = 0;
        done  = 0;
    end

    always @(posedge clk) begin
        done <= 0;

        if (!busy) begin
            if (valid) begin
                busy <= 1;
                k    <= 0;
                if (angle_in > 16384 || angle_in < -16384) begin   // more than 90: flip
                    i     <= -i_in;
                    q     <= -q_in;
                    angle <= angle_in + 16'h8000;                  // 180 degrees, either way
                end
                else begin
                    i     <= i_in;
                    q     <= q_in;
                    angle <= angle_in;
                end
            end
        end
        else if (k == 14) begin
            i_out <= i_scaled[30:15];            // >> 15 after a Q1.15 multiply
            q_out <= q_scaled[30:15];
            busy  <= 0;
            done  <= 1;
        end
        else begin
            if (angle > 0) begin                 // still need to turn up
                i     <= i - (q >>> k);
                q     <= q + (i >>> k);
                angle <= angle - turn;
            end
            else begin                           // went too far: turn down
                i     <= i + (q >>> k);
                q     <= q - (i >>> k);
                angle <= angle + turn;
            end
            k <= k + 1;
        end
    end
endmodule
