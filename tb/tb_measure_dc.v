// Test for measure_dc: the shift of all five radios must match Python exactly.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_measure_dc tb/tb_measure_dc.v rtl/measure_dc.v && vvp build/tb_measure_dc
`timescale 1ns/1ps
module tb_measure_dc;
    reg                clk = 0, start = 0, valid = 0;
    reg         [15:0] i_in = 0, q_in = 0;
    wire signed [15:0] dc_i, dc_q;

    reg [8*80-1:0]     comment;
    reg [8*32-1:0]     name;
    reg [31:0]         skip_1;
    reg signed [15:0]  want_i, want_q;
    reg [15:0]         skip_2;
    integer            answers, still, fields, radio, n, errors = 0;

    measure_dc dut (.clk(clk), .start(start), .i_in(i_in), .q_in(q_in), .valid(valid),
                    .dc_i(dc_i), .dc_q(dc_q));

    always #18.5 clk = ~clk;    // about 27 MHz

    task new_signal;
        begin
            start = 1;
            @(negedge clk);
            start = 0;
        end
    endtask

    task send(input [15:0] i, input [15:0] q);
        begin
            i_in = i;
            q_in = q;
            valid = 1;
            @(negedge clk);
            valid = 0;
            repeat ($urandom % 3) @(negedge clk);    // samples do not always arrive on time
        end
    endtask

    initial begin
        answers = $fopen("test_vectors/signal_expected.hex", "r");
        if (answers == 0) begin
            $display("cannot open test_vectors: run this from the repo root");
            $finish;
        end
        fields = $fgets(comment, answers);    // skip the first line
        repeat (3) @(negedge clk);

        for (radio = 0; radio < 5; radio = radio + 1) begin
            fields = $fscanf(answers, "%h %h %h %h", skip_1, want_i, want_q, skip_2);
            $sformat(name, "test_vectors/still_%c.hex", "A" + radio);
            still = $fopen(name, "r");
            if (still == 0) begin
                $display("cannot open %0s", name);
                $finish;
            end
            fields = $fgets(comment, still);
            new_signal;
            for (n = 0; n < 2400; n = n + 1) begin
                fields = $fscanf(still, "%h %h", i_in, q_in);
                send(i_in, q_in);
            end
            $fclose(still);

            if (dc_i === want_i && dc_q === want_q)
                $display("PASS  radio %c: shift (%0d, %0d) matches Python", "A" + radio, dc_i, dc_q);
            else begin
                $display("FAIL  radio %c: shift (%0d, %0d), Python says (%0d, %0d)",
                         "A" + radio, dc_i, dc_q, want_i, want_q);
                errors = errors + 1;
            end
        end

        // 300 samples in one dot: only the first 256 may count. 256 x -32768 / 1024 = -8192.
        new_signal;
        for (n = 0; n < 300; n = n + 1) send(16'h8000, 16'h8000);
        if (dc_i === -16'sd8192 && dc_q === -16'sd8192) $display("PASS  extra samples in a full dot are ignored");
        else begin
            $display("FAIL  extra samples in a full dot: got (%0d, %0d), expected (-8192, -8192)", dc_i, dc_q);
            errors = errors + 1;
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
