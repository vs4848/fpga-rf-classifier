// Test for pick_radio: 513 mystery radios, and every pick must match Python.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_pick_radio tb/tb_pick_radio.v rtl/pick_radio.v && vvp build/tb_pick_radio
`timescale 1ns/1ps
module tb_pick_radio;
    reg          clk = 0, start = 0;
    reg  [31:0]  step = 0;
    reg  [15:0]  dc_i = 0, dc_q = 0;
    wire [2:0]   best_radio;
    wire [19:0]  best_distance;
    wire         done;

    reg [8*80-1:0] comment;
    reg [15:0]     want;
    integer        file, fields, ticks, k, tests = 0, wrong = 0;
    integer        picked [0:4];

    pick_radio dut (.clk(clk), .start(start), .step(step), .dc_i(dc_i), .dc_q(dc_q),
                    .best_radio(best_radio), .best_distance(best_distance), .done(done));

    always #18.5 clk = ~clk;    // about 27 MHz

    initial begin
        for (k = 0; k < 5; k = k + 1) picked[k] = 0;
        file = $fopen("test_vectors/pick_radio.hex", "r");
        if (file == 0) begin
            $display("cannot open test_vectors: run this from the repo root");
            $finish;
        end
        fields = $fgets(comment, file);    // skip the first line
        repeat (3) @(negedge clk);

        while ($fscanf(file, "%h %h %h %h", step, dc_i, dc_q, want) == 4) begin
            start = 1;
            @(negedge clk);
            start = 0;
            ticks = 1;
            while (done !== 1'b1 && ticks < 50) begin @(negedge clk); ticks = ticks + 1; end
            if (done !== 1'b1 || best_radio !== want[2:0]) begin
                if (wrong < 3)
                    $display("  step=%0d dc=(%0d, %0d): picked %c, Python says %c", $signed(step),
                             $signed(dc_i), $signed(dc_q), "A" + best_radio, "A" + want[2:0]);
                wrong = wrong + 1;
            end
            else picked[want] = picked[want] + 1;
            tests = tests + 1;
        end
        $fclose(file);

        $display("%0d mystery radios, %0d wrong, %0d ticks each", tests, wrong, ticks);
        $display("right picks: A=%0d B=%0d C=%0d D=%0d E=%0d", picked[0], picked[1], picked[2], picked[3], picked[4]);
        if (tests == 513 && wrong == 0) $display("ALL TESTS PASSED");
        else                            $display("TEST FAILED");
        $finish;
    end
endmodule
