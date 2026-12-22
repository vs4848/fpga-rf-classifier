// Test for cordic_angle and cordic_rotate: every answer must match the Python model exactly.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_cordic tb/tb_cordic.v rtl/cordic_angle.v rtl/cordic_rotate.v rtl/cordic_table.v && vvp build/tb_cordic
`timescale 1ns/1ps
module tb_cordic;
    reg         clk = 0;
    reg  [15:0] i_in = 0, q_in = 0, angle_in = 0;
    reg         a_valid = 0, r_valid = 0;
    wire        a_ready, a_done, r_ready, r_done;
    wire [15:0] a_angle, r_i, r_q;

    integer     file, fields, tests, wrong, ticks, total_wrong = 0;
    reg [8*80-1:0] comment;
    reg [15:0]  want_1, want_2;

    cordic_angle finder (.clk(clk), .i_in(i_in), .q_in(q_in), .valid(a_valid),
                         .ready(a_ready), .angle(a_angle), .done(a_done));
    cordic_rotate turner (.clk(clk), .i_in(i_in), .q_in(q_in), .angle_in(angle_in), .valid(r_valid),
                          .ready(r_ready), .i_out(r_i), .q_out(r_q), .done(r_done));

    always #18.5 clk = ~clk;    // about 27 MHz

    task open_file(input [8*40-1:0] name);
        begin
            file = $fopen(name, "r");
            if (file == 0) begin
                $display("cannot open %0s: run this from the repo root", name);
                $finish;
            end
            fields = $fgets(comment, file);    // skip the first line
            tests = 0;
            wrong = 0;
        end
    endtask

    task finish_file(input [8*16-1:0] name, input integer minimum);
        begin
            $fclose(file);
            if (wrong == 0 && tests >= minimum) $display("PASS  %0s: %0d of %0d match Python, %0d ticks each", name, tests, tests, ticks);
            else                                $display("FAIL  %0s: %0d wrong out of %0d", name, wrong, tests);
            if (wrong != 0 || tests < minimum) total_wrong = total_wrong + 1;
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);

        open_file("test_vectors/cordic_angle.hex");
        while ($fscanf(file, "%h %h %h", i_in, q_in, want_1) == 3) begin
            a_valid = 1;
            @(negedge clk);
            a_valid = 0;
            ticks = 1;
            while (a_done !== 1'b1 && ticks < 50) begin @(negedge clk); ticks = ticks + 1; end
            if (a_angle !== want_1 || a_done !== 1'b1) begin
                if (wrong < 3) $display("  i=%0d q=%0d: angle %0d, Python says %0d", $signed(i_in), $signed(q_in), $signed(a_angle), $signed(want_1));
                wrong = wrong + 1;
            end
            tests = tests + 1;
        end
        finish_file("cordic_angle", 500);

        open_file("test_vectors/cordic_rotate.hex");
        while ($fscanf(file, "%h %h %h %h %h", i_in, q_in, angle_in, want_1, want_2) == 5) begin
            r_valid = 1;
            @(negedge clk);
            r_valid = 0;
            ticks = 1;
            while (r_done !== 1'b1 && ticks < 50) begin @(negedge clk); ticks = ticks + 1; end
            if (r_i !== want_1 || r_q !== want_2 || r_done !== 1'b1) begin
                if (wrong < 3) $display("  i=%0d q=%0d angle=%0d: got (%0d, %0d), Python says (%0d, %0d)", $signed(i_in), $signed(q_in), $signed(angle_in),
                                        $signed(r_i), $signed(r_q), $signed(want_1), $signed(want_2));
                wrong = wrong + 1;
            end
            tests = tests + 1;
        end
        finish_file("cordic_rotate", 500);

        if (total_wrong == 0) $display("ALL TESTS PASSED");
        else                  $display("TESTS FAILED");
        $finish;
    end
endmodule
