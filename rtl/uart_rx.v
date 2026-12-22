// UART receiver: watches the wire and rebuilds each byte.
module uart_rx #(
    parameter CLKS_PER_BIT = 234     // clock ticks per bit: 27 MHz / 115200
) (
    input  wire       clk,
    input  wire       rx,            // the wire
    output reg  [7:0] data,          // the received byte
    output reg        valid          // 1 for one tick when data is ready
);
    reg       rx_first  = 1;         // rx after one register
    reg       rx_sync   = 1;         // rx after two: safe to use
    reg [3:0] bits_left = 0;         // bits still to read; 0 = idle
    reg [7:0] count     = 0;         // ticks until the next read

    initial begin
        data  = 0;
        valid = 0;
    end

    always @(posedge clk) begin
        rx_first <= rx;
        rx_sync  <= rx_first;
        valid    <= 0;

        if (bits_left == 0) begin                 // idle, watching for the drop
            if (rx_sync == 0) begin
                bits_left <= 10;
                count     <= CLKS_PER_BIT/2 - 1;  // wait to the middle of START
            end
        end
        else if (count != 0) begin                // still waiting
            count <= count - 1;
        end
        else begin                                // count hit 0: read the wire now
            count     <= CLKS_PER_BIT - 1;        // wait to the middle of the next bit
            bits_left <= bits_left - 1;

            if (bits_left == 10) begin            // this is START
                if (rx_sync == 1)
                    bits_left <= 0;               // noise blip, back to idle
            end
            else if (bits_left == 1) begin        // this is STOP
                if (rx_sync == 1)
                    valid <= 1;                   // good byte, announce it
            end
            else begin                            // one of the 8 data bits
                data <= {rx_sync, data[7:1]};
            end
        end
    end
endmodule
