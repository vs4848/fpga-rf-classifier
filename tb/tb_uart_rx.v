// Test for uart_rx: drives the wire by hand and checks which bytes come out.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_uart_rx tb/tb_uart_rx.v rtl/uart_rx.v && vvp build/tb_uart_rx
`timescale 1ns/1ps
module tb_uart_rx;
    localparam CLKS = 234;

    reg        clk = 0;
    reg        rx  = 1;
    wire [7:0] data;
    wire       valid;
    integer    errors = 0;
    integer    pulses = 0;      // ticks where valid was 1
    reg  [7:0] got    = 0;      // data on the last of those ticks

    uart_rx #(.CLKS_PER_BIT(CLKS)) dut (
        .clk(clk), .rx(rx), .data(data), .valid(valid)
    );

    always #18.5 clk = ~clk;    // about 27 MHz

    always @(negedge clk)
        if (valid !== 1'b0) begin
            pulses = pulses + 1;
            got    = data;
        end

    // Put one byte on the wire, bit_ticks per bit.
    task send(input [7:0] value, input integer bit_ticks);
        reg [9:0] bits;
        integer   n;
        begin
            bits = {1'b1, value, 1'b0};    // STOP, data, START
            for (n = 0; n < 10; n = n + 1) begin
                rx = bits[n];
                repeat (bit_ticks) @(negedge clk);
            end
        end
    endtask

    task check_byte(input [7:0] value, input integer bit_ticks);
        begin
            pulses = 0;
            send(value, bit_ticks);
            if (pulses == 1 && got === value)
                $display("PASS  received 0x%h (%0d ticks per bit)", value, bit_ticks);
            else begin
                $display("FAIL  sent 0x%h (%0d ticks per bit): valid was 1 for %0d ticks (expected 1), last data 0x%h",
                         value, bit_ticks, pulses, got);
                errors = errors + 1;
                repeat (20 * CLKS) @(negedge clk);    // let it settle
            end
        end
    endtask

    task check_silent(input [8*24-1:0] name);
        begin
            repeat (12 * CLKS) @(negedge clk);
            if (pulses == 0) $display("PASS  no byte from %0s", name);
            else begin
                $display("FAIL  %0s produced a byte (0x%h)", name, got);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        repeat (5) @(negedge clk);
        pulses = 0;
        check_silent("an idle wire");

        // Back to back, no gap between bytes.
        check_byte(8'h05, CLKS);
        check_byte(8'h41, CLKS);
        check_byte(8'h00, CLKS);
        check_byte(8'hFF, CLKS);
        check_byte(8'hA7, CLKS);

        // The sender's clock is about 4% fast, then 4% slow.
        check_byte(8'h41, CLKS - 9);
        check_byte(8'hA7, CLKS - 9);
        check_byte(8'h41, CLKS + 9);
        check_byte(8'hA7, CLKS + 9);

        // A short drop that is not a START.
        rx = 1; repeat (2 * CLKS) @(negedge clk);
        pulses = 0;
        rx = 0; repeat (40) @(negedge clk);
        rx = 1;
        check_silent("a noise blip");

        // The wire is still 0 in the middle of STOP.
        pulses = 0;
        rx = 0; repeat (9 * CLKS + (3 * CLKS) / 4) @(negedge clk);
        rx = 1;
        check_silent("a bad STOP");

        check_byte(8'h3C, CLKS);

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
