// Finds the angle of the arrow (i, q), where 32768 means 180 degrees.
// One CORDIC step per tick: 1 tick to load, then 14 steps.
module cordic_angle (
    input  wire               clk,
    input  wire signed [15:0] i_in,
    input  wire signed [15:0] q_in,
    input  wire               valid,     // 1 = there is an arrow for us
    output wire               ready,     // 1 = we are free
    output reg         [15:0] angle,
    output reg                done       // 1 for one tick when angle is ready
);
    reg signed [17:0] i = 0;             // 18 bits: the arrow grows by 1.647
    reg signed [17:0] q = 0;
    reg        [3:0]  k = 0;             // which step we are on
    reg               busy = 0;
    wire       [15:0] turn;              // ANGLES[k]

    cordic_table table_i (.k(k), .turn(turn));

    assign ready = !busy;

    initial begin
        angle = 0;
        done  = 0;
    end

    always @(posedge clk) begin
        done <= 0;

        if (!busy) begin
            if (valid) begin
                busy <= 1;
                k    <= 0;
                if (i_in < 0) begin              // points left: flip by 180 degrees
                    i     <= -i_in;
                    q     <= -q_in;
                    angle <= 16'd32768;
                end
                else begin
                    i     <= i_in;
                    q     <= q_in;
                    angle <= 0;
                end
            end
        end
        else begin
            if (q > 0) begin                     // above the line: turn down
                i     <= i + (q >>> k);
                q     <= q - (i >>> k);
                angle <= angle + turn;
            end
            else begin                           // below the line: turn up
                i     <= i - (q >>> k);
                q     <= q + (i >>> k);
                angle <= angle - turn;
            end

            k <= k + 1;
            if (k == 13) begin                   // that was the last step
                busy <= 0;
                done <= 1;
            end
        end
    end
endmodule
