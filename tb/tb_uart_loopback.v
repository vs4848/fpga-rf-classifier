// Loopback test: uart_tx feeds uart_rx, and every byte must come back unchanged.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_uart_loopback tb/tb_uart_loopback.v rtl/uart_tx.v rtl/uart_rx.v && vvp build/tb_uart_loopback
`timescale 1ns/1ps
module tb_uart_loopback;
    reg        clk     = 0;
    reg  [7:0] data_in = 0;
    reg        send    = 0;
    wire       ready;
    wire       line;            // the wire between the two modules
    wire [7:0] data_out;
    wire       got;

    integer    received = 0;    // bytes that came out so far
    integer    errors   = 0;
    integer    n;

    uart_tx sender   (.clk(clk), .data(data_in),  .valid(send), .ready(ready), .tx(line));
    uart_rx receiver (.clk(clk), .data(data_out), .valid(got),  .rx(line));

    always #18.5 clk = ~clk;    // about 27 MHz

    // Bytes go in as 0, 1, 2, ... 255, so they must come out in that order.
    always @(negedge clk)
        if (got !== 1'b0) begin
            if (data_out !== received[7:0]) begin
                if (errors < 5)
                    $display("FAIL  byte %0d came back as %0d", received, data_out);
                errors = errors + 1;
            end
            received = received + 1;
        end

    initial begin
        repeat (5) @(negedge clk);
        for (n = 0; n < 256; n = n + 1) begin
            data_in = n[7:0];
            send    = 1;
            while (ready !== 1'b1) @(negedge clk);    // hold the byte until it is taken
            @(negedge clk);
        end
        send = 0;
        repeat (3000) @(negedge clk);                 // let the last byte finish

        $display("sent 256 bytes, received %0d, wrong %0d", received, errors);
        if (received == 256 && errors == 0) $display("ALL TESTS PASSED");
        else                                $display("TEST FAILED");
        $finish;
    end
endmodule
