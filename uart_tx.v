module uart_tx #(
    parameter integer CLOCKS_PER_BIT = 16
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       valid,
    input  wire [7:0] data,
    output wire       ready,
    output wire       tx
);
    localparam integer COUNT_WIDTH = CLOCKS_PER_BIT < 2 ? 1 : $clog2(CLOCKS_PER_BIT);
    localparam [COUNT_WIDTH-1:0] LAST_CLOCK = CLOCKS_PER_BIT - 1;

    reg [COUNT_WIDTH-1:0] bit_clock;
    reg [3:0] bits_remaining;
    reg [9:0] frame;

    assign ready = rst_n && bits_remaining == 0;
    assign tx = ready ? 1'b1 : frame[0];

    always @(posedge clk) begin
        if (!rst_n) begin
            bit_clock <= 0;
            bits_remaining <= 0;
            frame <= 10'h3ff;
        end else if (ready) begin
            if (valid) begin
                frame <= {1'b1, data, 1'b0};
                bits_remaining <= 10;
                bit_clock <= 0;
            end
        end else if (bit_clock == LAST_CLOCK) begin
            frame <= {1'b1, frame[9:1]};
            bits_remaining <= bits_remaining - 1'b1;
            bit_clock <= 0;
        end else begin
            bit_clock <= bit_clock + 1'b1;
        end
    end
endmodule
