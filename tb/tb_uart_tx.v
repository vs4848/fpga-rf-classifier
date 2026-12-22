// Test for uart_tx: sends bytes and checks the wire on every clock tick.
// Run from the repo root:
//   iverilog -g2012 -o build/tb_uart_tx tb/tb_uart_tx.v rtl/uart_tx.v && vvp build/tb_uart_tx
`timescale 1ns/1ps
module tb_uart_tx;
    localparam CLKS = 234;

    reg        clk   = 0;
    reg  [7:0] data  = 0;
    reg        valid = 0;
    wire       ready;
    wire       tx;
    integer    errors = 0;

    uart_tx #(.CLKS_PER_BIT(CLKS)) dut (
        .clk(clk), .data(data), .valid(valid), .ready(ready), .tx(tx)
    );

    always #18.5 clk = ~clk;    // about 27 MHz

    task check_byte(input [7:0] value);
        reg [9:0] expected;
        integer   bit_number, tick, bad;
        begin
            expected = {1'b1, value, 1'b0};    // STOP, data, START
            bad = 0;
            data  = value;
            valid = 1;
            @(negedge clk);                    // the byte is taken on the tick before this
            valid = 0;
            data  = ~value;                    // must not matter any more
            for (bit_number = 0; bit_number < 10; bit_number = bit_number + 1)
                for (tick = 0; tick < CLKS; tick = tick + 1) begin
                    if (tx !== expected[bit_number] || ready !== 1'b0) begin
                        if (bad == 0)
                            $display("  first problem: wire position %0d (0=START, 9=STOP), tick %0d: tx=%b expected %b, ready=%b expected 0",
                                     bit_number, tick, tx, expected[bit_number], ready);
                        bad = bad + 1;
                    end
                    @(negedge clk);
                end
            if (ready !== 1'b1 || tx !== 1'b1) begin
                $display("  after the byte: ready=%b tx=%b, expected both 1", ready, tx);
                bad = bad + 1;
            end
            if (bad == 0) $display("PASS  sent 0x%h", value);
            else begin
                $display("FAIL  sent 0x%h", value);
                errors = errors + 1;
                repeat (20 * CLKS) @(negedge clk);    // let it settle before the next byte
            end
        end
    endtask

    initial begin
        repeat (5) @(negedge clk);
        if (tx !== 1'b1 || ready !== 1'b1) begin
            $display("FAIL  idle: tx=%b ready=%b, expected both 1", tx, ready);
            errors = errors + 1;
        end else $display("PASS  idle");
        check_byte(8'h41);
        check_byte(8'h00);
        check_byte(8'hFF);
        check_byte(8'h55);
        check_byte(8'hA7);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
