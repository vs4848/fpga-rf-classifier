// Test for the full chip: all five radios go in over UART, and the answers that come
// back over UART must match Python. The UART runs faster than on the board to save time.
// Run from the repo root:
//   iverilog -g2012 -s tb_top -o build/tb_top tb/tb_top.v rtl/*.v && vvp build/tb_top
`timescale 1ns/1ps
module tb_top;
    localparam CLKS    = 16;
    localparam TIMEOUT = 5000;

    reg  clk = 0;
    reg  rx  = 1;
    wire tx;

    reg [8*80-1:0] comment;
    reg [8*32-1:0] name;
    reg [31:0]     want_step [0:4];
    reg [15:0]     want_i [0:4], want_q [0:4], want_radio [0:4];
    reg [15:0]     i, q;
    reg [71:0]     reply = 0;
    integer        got = 0;             // answer bytes received for this signal
    integer        file, fields, k, n, round, ticks, last_byte, errors = 0;

    top #(.CLKS_PER_BIT(CLKS), .TIMEOUT(TIMEOUT)) dut (.clk(clk), .uart_rx_pin(rx), .uart_tx_pin(tx));

    always #18.5 clk = ~clk;    // about 27 MHz
    initial ticks = 0;
    always @(posedge clk) ticks = ticks + 1;

    // Listen to the answer without using our own receiver.
    reg [7:0] heard;
    integer   b;
    always @(negedge tx) begin
        repeat (CLKS + CLKS / 2) @(negedge clk);
        for (b = 0; b < 8; b = b + 1) begin
            heard[b] = tx;
            repeat (CLKS) @(negedge clk);
        end
        if (tx !== 1'b1) begin
            $display("FAIL  bad STOP bit in the answer");
            errors = errors + 1;
        end
        reply = {heard, reply[71:8]};
        got   = got + 1;
    end

    task send_byte(input [7:0] value);
        reg [9:0] bits;
        integer   m;
        begin
            bits = {1'b1, value, 1'b0};
            for (m = 0; m < 10; m = m + 1) begin
                rx = bits[m];
                repeat (CLKS) @(negedge clk);
            end
        end
    endtask

    task send_signal(input integer radio, input integer samples);
        begin
            $sformat(name, "test_vectors/signal_%c.hex", "A" + radio);
            file = $fopen(name, "r");
            if (file == 0) begin
                $display("cannot open %0s: run this from the repo root", name);
                $finish;
            end
            fields = $fgets(comment, file);
            for (n = 0; n < samples; n = n + 1) begin
                fields = $fscanf(file, "%h %h", i, q);
                send_byte(i[7:0]); send_byte(i[15:8]);
                send_byte(q[7:0]); send_byte(q[15:8]);
            end
            $fclose(file);
            last_byte = ticks;
        end
    endtask

    task check_signal(input integer radio);
        integer waited;
        begin
            got = 0;
            send_signal(radio, 2400);
            waited = 0;
            while (got < 9 && waited < 100000) begin @(negedge clk); waited = waited + 1; end
            repeat (20 * CLKS) @(negedge clk);
            if (got == 9 && reply[7:0] === "A" + want_radio[radio] && reply[39:8] === want_step[radio]
                && reply[55:40] === want_i[radio] && reply[71:56] === want_q[radio])
                $display("PASS  sent radio %c, chip answered %c (spin %0d, shift %0d, %0d)", "A" + radio, reply[7:0],
                         $signed(reply[39:8]), $signed(reply[55:40]), $signed(reply[71:56]));
            else begin
                $display("FAIL  sent radio %c, got %0d bytes: %h", "A" + radio, got, reply);
                errors = errors + 1;
            end
        end
    endtask

    integer done_at;
    initial done_at = 0;
    always @(posedge clk) if (dut.done) done_at = ticks;

    initial begin
        file = $fopen("test_vectors/signal_expected.hex", "r");
        if (file == 0) begin
            $display("cannot open test_vectors: run this from the repo root");
            $finish;
        end
        fields = $fgets(comment, file);
        for (k = 0; k < 5; k = k + 1)
            fields = $fscanf(file, "%h %h %h %h", want_step[k], want_i[k], want_q[k], want_radio[k]);
        $fclose(file);
        repeat (50) @(negedge clk);

        for (k = 0; k < 5; k = k + 1) check_signal(k);
        $display("      answer ready %0d ticks after the last sample", done_at - last_byte);

        // Stop halfway through a signal, and halfway through a sample. The chip must recover.
        got = 0;
        send_signal(3, 1000);
        send_byte(8'h12);
        repeat (2 * TIMEOUT) @(negedge clk);
        if (got != 0) begin
            $display("FAIL  the chip answered a half-sent signal");
            errors = errors + 1;
        end
        else $display("PASS  a half-sent signal is dropped");
        check_signal(4);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
