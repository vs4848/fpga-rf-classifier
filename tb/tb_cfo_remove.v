// Test for cfo_remove: every turned-back sample of all five radios must match Python exactly.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_cfo_remove tb/tb_cfo_remove.v rtl/cfo_remove.v rtl/cordic_rotate.v rtl/cordic_table.v && vvp build/tb_cfo_remove
`timescale 1ns/1ps
module tb_cfo_remove;
    localparam SAMPLES = 2400;

    reg                clk = 0, start = 0, valid = 0;
    reg         [15:0] i_in = 0, q_in = 0;
    reg         [31:0] step = 0;
    wire               ready, done;
    wire        [15:0] i_out, q_out;

    reg [8*80-1:0]     comment;
    reg [8*32-1:0]     name;
    reg [15:0]         want_i, want_q, skip_1, skip_2, skip_3;
    integer            answers, samples, still, fields, radio, n, ticks, wrong, errors = 0;

    cfo_remove dut (.clk(clk), .start(start), .step(step), .i_in(i_in), .q_in(q_in), .valid(valid),
                    .ready(ready), .i_out(i_out), .q_out(q_out), .done(done));

    always #18.5 clk = ~clk;    // about 27 MHz

    task must_open(input integer file);
        if (file == 0) begin
            $display("cannot open test_vectors: run this from the repo root");
            $finish;
        end
    endtask

    initial begin
        answers = $fopen("test_vectors/signal_expected.hex", "r");
        must_open(answers);
        fields = $fgets(comment, answers);    // skip the first line
        repeat (3) @(negedge clk);

        for (radio = 0; radio < 5; radio = radio + 1) begin
            fields = $fscanf(answers, "%h %h %h %h", step, skip_1, skip_2, skip_3);
            $sformat(name, "test_vectors/signal_%c.hex", "A" + radio);
            samples = $fopen(name, "r");
            must_open(samples);
            $sformat(name, "test_vectors/still_%c.hex", "A" + radio);
            still = $fopen(name, "r");
            must_open(still);
            fields = $fgets(comment, samples);
            fields = $fgets(comment, still);
            wrong  = 0;

            start = 1;
            @(negedge clk);
            start = 0;

            for (n = 0; n < SAMPLES; n = n + 1) begin
                fields = $fscanf(samples, "%h %h", i_in, q_in);
                fields = fields + $fscanf(still, "%h %h", want_i, want_q);
                valid = 1;
                @(negedge clk);
                valid = 0;
                ticks = 1;
                while (done !== 1'b1 && ticks < 50) begin @(negedge clk); ticks = ticks + 1; end
                if (fields != 4 || done !== 1'b1 || i_out !== want_i || q_out !== want_q) begin
                    if (wrong == 0)
                        $display("  first problem at sample %0d: got (%0d, %0d), Python says (%0d, %0d)", n,
                                 $signed(i_out), $signed(q_out), $signed(want_i), $signed(want_q));
                    wrong = wrong + 1;
                end
                repeat ($urandom % 3) @(negedge clk);    // samples do not always arrive on time
            end
            $fclose(samples);
            $fclose(still);

            if (wrong == 0) $display("PASS  radio %c: all %0d samples match Python", "A" + radio, SAMPLES);
            else begin
                $display("FAIL  radio %c: %0d of %0d samples wrong", "A" + radio, wrong, SAMPLES);
                errors = errors + 1;
            end
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
