// Test for cfo_estimate: the spin of all five radios must match the Python model exactly.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_cfo_estimate tb/tb_cfo_estimate.v rtl/cfo_estimate.v rtl/cordic_angle.v rtl/cordic_table.v && vvp build/tb_cfo_estimate
`timescale 1ns/1ps
module tb_cfo_estimate;
    localparam SAMPLES = 2400;

    reg                clk = 0, start = 0, valid = 0;
    reg         [15:0] i_in = 0, q_in = 0;
    wire               ready, done;
    wire signed [31:0] step;

    reg [8*80-1:0]     comment;
    reg [8*32-1:0]     name;
    reg signed [31:0]  want, got;
    reg [15:0]         skip_1, skip_2, skip_3;
    integer            answers, file, fields, radio, n, gap, pulses, ticks, errors = 0;

    cfo_estimate dut (.clk(clk), .start(start), .i_in(i_in), .q_in(q_in), .valid(valid),
                      .ready(ready), .step(step), .done(done));

    always #18.5 clk = ~clk;    // about 27 MHz

    always @(negedge clk) begin
        ticks = ticks + 1;
        if (done !== 1'b0) begin
            pulses = pulses + 1;
            got    = step;
        end
    end

    initial begin
        ticks = 0;
        pulses = 0;
        answers = $fopen("test_vectors/signal_expected.hex", "r");
        if (answers == 0) begin
            $display("cannot open test_vectors: run this from the repo root");
            $finish;
        end
        fields = $fgets(comment, answers);    // skip the first line
        repeat (3) @(negedge clk);

        for (radio = 0; radio < 5; radio = radio + 1) begin
            fields = $fscanf(answers, "%h %h %h %h", want, skip_1, skip_2, skip_3);
            if (fields != 4) begin
                $display("FAIL  answer line %0d could not be read", radio);
                errors = errors + 1;
            end
            $sformat(name, "test_vectors/signal_%c.hex", "A" + radio);
            file = $fopen(name, "r");
            if (file == 0) begin
                $display("cannot open %0s", name);
                $finish;
            end
            fields = $fgets(comment, file);

            while (ready !== 1'b1) @(negedge clk);
            start = 1;
            @(negedge clk);
            start  = 0;
            pulses = 0;
            ticks  = 0;

            for (n = 0; n < SAMPLES; n = n + 1) begin
                fields = $fscanf(file, "%h %h", i_in, q_in);
                if (fields != 2) begin
                    $display("FAIL  %0s sample %0d could not be read", name, n);
                    errors = errors + 1;
                end
                valid = 1;
                while (ready !== 1'b1) @(negedge clk);    // hold the sample until it is taken
                @(negedge clk);
                valid = 0;
                gap = (radio == 0) ? 0 : $urandom % 4;    // samples do not always arrive on time
                repeat (gap) @(negedge clk);
            end
            repeat (40) @(negedge clk);
            $fclose(file);

            if (pulses == 1 && got === want)
                $display("PASS  radio %c: step %0d matches Python", "A" + radio, got);
            else begin
                $display("FAIL  radio %c: step %0d, Python says %0d (done was 1 for %0d ticks, expected 1)",
                         "A" + radio, got, want, pulses);
                errors = errors + 1;
            end
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
