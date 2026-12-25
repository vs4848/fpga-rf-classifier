// The full chip: samples come in over UART, the answer goes back over UART.
//
// In:  2400 samples of 4 bytes each: i low byte, i high byte, q low byte, q high byte.
// Out: 9 bytes: the radio's letter, then the spin (4 bytes) and the shift (2 + 2 bytes),
//      each with its low byte first.
// Wait for the answer before sending the next signal.
module top #(
    parameter NUM_RADIOS   = 5,          // how many known radios to compare with, up to 30
    parameter CLKS_PER_BIT = 234,        // 27 MHz / 115200
    parameter TIMEOUT      = 2_700_000   // 0.1 s of silence: give up on a half-sent signal
) (
    input  wire clk,
    input  wire uart_rx_pin,
    output wire uart_tx_pin
);
    // Bytes in.
    wire [7:0] byte_in;
    wire       byte_valid;
    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) receiver (.clk(clk), .rx(uart_rx_pin),
                                                     .data(byte_in), .valid(byte_valid));

    // Four bytes make one sample.
    reg [31:0] sample       = 0;         // q in the top half, i in the bottom half
    reg [1:0]  bytes_held   = 0;
    reg        sample_valid = 0;
    wire       sample_ready;

    // Watch for a signal that stops halfway.
    reg [21:0] silence = 0;
    wire       partial;
    wire       restart = (silence == TIMEOUT);

    always @(posedge clk) begin
        if (sample_ready)
            sample_valid <= 0;

        if (restart) begin
            bytes_held <= 0;
            silence    <= 0;
        end
        else if (byte_valid) begin
            sample     <= {byte_in, sample[31:8]};
            bytes_held <= bytes_held + 1;
            silence    <= 0;
            if (bytes_held == 3)
                sample_valid <= 1;
        end
        else if (partial || bytes_held != 0)
            silence <= silence + 1;
        else
            silence <= 0;
    end

    // The classifier.
    wire [4:0]  radio;
    wire [31:0] step;
    wire [15:0] dc_i, dc_q;
    wire        done;
    classifier #(.NUM_RADIOS(NUM_RADIOS)) chip (.clk(clk), .restart(restart), .i_in(sample[15:0]), .q_in(sample[31:16]),
                     .valid(sample_valid), .ready(sample_ready), .partial(partial),
                     .radio(radio), .step(step), .dc_i(dc_i), .dc_q(dc_q), .done(done));

    // Radios 0 to 25 are A to Z, and 26 to 29 are a to d.
    wire [7:0] letter = (radio < 26 ? 8'h41 : 8'h47) + radio;

    // The answer, one byte at a time, lowest byte first.
    reg [71:0] answer     = 0;
    reg [3:0]  bytes_left = 0;
    wire       tx_ready;
    wire       tx_valid = (bytes_left != 0);

    always @(posedge clk) begin
        if (done) begin
            answer     <= {dc_q, dc_i, step, letter};
            bytes_left <= 9;
        end
        else if (tx_valid && tx_ready) begin
            answer     <= answer >> 8;
            bytes_left <= bytes_left - 1;
        end
    end

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) sender (.clk(clk), .data(answer[7:0]), .valid(tx_valid),
                                                   .ready(tx_ready), .tx(uart_tx_pin));
endmodule
