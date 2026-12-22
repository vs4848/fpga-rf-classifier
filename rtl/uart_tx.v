// UART transmitter: sends one byte as START, 8 data bits (rightmost first), STOP.
module uart_tx #(
    parameter CLKS_PER_BIT = 234     // clock ticks per bit: 27 MHz / 115200
) (
    input  wire       clk,
    input  wire [7:0] data,          // the byte to send
    input  wire       valid,         // 1 = there is a byte for us
    output wire       ready,         // 1 = we are free
    output wire       tx             // the wire
);
    reg [9:0] shift     = 10'h3FF;   // bits waiting to go out; all 1s = idle
    reg [3:0] bits_left = 0;         // bits still to send
    reg [7:0] count     = 0;         // ticks spent on the current bit

    assign ready = (bits_left == 0);
    assign tx    = shift[0];

    always @(posedge clk) begin
        if (ready) begin
            if (valid) begin
                shift     <= {1'b1, data, 1'b0};    // STOP, data, START
                bits_left <= 10;
                count     <= 0;
            end
        end else if (count == CLKS_PER_BIT - 1) begin
            count     <= 0;
            shift     <= {1'b1, shift[9:1]};        // next bit onto the wire
            bits_left <= bits_left - 1;
        end else begin
            count <= count + 1;
        end
    end
endmodule
