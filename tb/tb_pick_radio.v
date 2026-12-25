// Test for pick_radio with 5, 15 and 30 known radios: every pick must match Python.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_pick_radio tb/tb_pick_radio.v rtl/pick_radio.v && vvp build/tb_pick_radio
`timescale 1ns/1ps
module tb_pick_radio;
    reg          clk = 0, start = 0;
    reg  [31:0]  step = 0;
    reg  [15:0]  dc_i = 0, dc_q = 0;
    wire [4:0]   best_radio [0:2];
    wire [2:0]   done;

    reg [8*80-1:0] comment;
    reg [15:0]     want;
    integer        file, fields, ticks, tests, wrong, failures = 0;

    // Three pickers share the same inputs.
    pick_radio #(.NUM_RADIOS(5))  dut5  (.clk(clk), .start(start), .step(step), .dc_i(dc_i), .dc_q(dc_q),
                                         .best_radio(best_radio[0]), .best_distance(), .done(done[0]));
    pick_radio #(.NUM_RADIOS(15)) dut15 (.clk(clk), .start(start), .step(step), .dc_i(dc_i), .dc_q(dc_q),
                                         .best_radio(best_radio[1]), .best_distance(), .done(done[1]));
    pick_radio #(.NUM_RADIOS(30)) dut30 (.clk(clk), .start(start), .step(step), .dc_i(dc_i), .dc_q(dc_q),
                                         .best_radio(best_radio[2]), .best_distance(), .done(done[2]));

    always #18.5 clk = ~clk;    // about 27 MHz

    task run(input integer which, input integer radios, input [8*32-1:0] name);
        begin
            tests = 0;
            wrong = 0;
            file = $fopen(name, "r");
            if (file == 0) begin
                $display("cannot open %0s: run this from the repo root", name);
                $finish;
            end
            fields = $fgets(comment, file);    // skip the first line
            repeat (40) @(negedge clk);

            while ($fscanf(file, "%h %h %h %h", step, dc_i, dc_q, want) == 4) begin
                start = 1;
                @(negedge clk);
                start = 0;
                ticks = 1;
                while (done[which] !== 1'b1 && ticks < 50) begin @(negedge clk); ticks = ticks + 1; end
                if (done[which] !== 1'b1 || best_radio[which] !== want[4:0]) begin
                    if (wrong < 3)
                        $display("  step=%0d dc=(%0d, %0d): picked %0d, Python says %0d", $signed(step),
                                 $signed(dc_i), $signed(dc_q), best_radio[which], want);
                    wrong = wrong + 1;
                end
                tests = tests + 1;
            end
            $fclose(file);
            $display("%0d known radios: %0d picks, %0d wrong, %0d ticks each", radios, tests, wrong, ticks);
            if (wrong != 0 || tests != 508 + radios) failures = failures + 1;
        end
    endtask

    initial begin
        run(0, 5,  "test_vectors/pick_radio.hex");
        run(1, 15, "test_vectors/pick_radio_15.hex");
        run(2, 30, "test_vectors/pick_radio_30.hex");
        if (failures == 0) $display("ALL TESTS PASSED");
        else               $display("TEST FAILED");
        $finish;
    end
endmodule
