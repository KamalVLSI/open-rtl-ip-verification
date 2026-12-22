`timescale 1ns/1ps

module uart_tb;
    localparam integer CLOCKS_PER_BIT = 16;

    reg clk = 0;
    reg rst_n = 0;
    reg ena = 1;
    reg valid = 0;
    reg [7:0] data = 0;
    wire [7:0] dedicated_out;
    wire [7:0] bidirectional_out;
    wire [7:0] bidirectional_enable;
    wire tx = dedicated_out[0];
    wire ready = dedicated_out[1];
    integer value;

    always #5 clk = ~clk;

    tt_um_kamalvlsi_uart dut (
        .ui_in(data), .uo_out(dedicated_out), .uio_in({7'b0, valid}),
        .uio_out(bidirectional_out), .uio_oe(bidirectional_enable),
        .ena(ena), .clk(clk), .rst_n(rst_n)
    );

    task send_and_check(input [7:0] payload);
        reg [9:0] expected;
        integer frame_bit;
        integer cycle;
        begin
            expected = {1'b1, payload, 1'b0};
            if (ready !== 1'b1) $fatal(1, "Transmitter did not become ready");
            data = payload;
            valid = 1;
            @(negedge clk);
            // Keep valid asserted and change data while the transmitter is busy.
            data = ~payload;
            for (frame_bit = 0; frame_bit < 10; frame_bit = frame_bit + 1) begin
                for (cycle = 0; cycle < CLOCKS_PER_BIT; cycle = cycle + 1) begin
                    if (tx !== expected[frame_bit] || ready !== 1'b0)
                        $fatal(1, "Payload %h bit %0d cycle %0d: TX=%b READY=%b",
                               payload, frame_bit, cycle, tx, ready);
                    if (frame_bit == 9 && cycle == CLOCKS_PER_BIT - 1) valid = 0;
                    @(negedge clk);
                end
            end
            if ({ready, tx} !== 2'b11) $fatal(1, "Incorrect idle after frame");
        end
    endtask

    initial begin
        if ($test$plusargs("WAVES")) begin
            $dumpfile("uart.vcd");
            $dumpvars(0, uart_tb);
        end
        repeat (2) @(negedge clk);
        rst_n = 1;
        #1;
        if ({bidirectional_enable, bidirectional_out, dedicated_out} !== 24'h000003)
            $fatal(1, "Unexpected idle or output enables");

        for (value = 0; value < 256; value = value + 1) send_and_check(value[7:0]);

        ena = 0;
        valid = 1;
        repeat (4) @(negedge clk);
        if ({ready, tx} !== 2'b01) $fatal(1, "Disabled interface accepted a byte");
        ena = 1;
        data = 8'h5a;
        @(negedge clk);
        if ({ready, tx} !== 2'b00) $fatal(1, "Frame did not start");
        rst_n = 0;
        valid = 0;
        @(negedge clk);
        if (tx !== 1 || ready !== 0) $fatal(1, "Reset failed to cancel the frame");
        rst_n = 1;
        #1;
        send_and_check(8'ha5);

        $display("PASS UART: all 256 byte values, 16 clocks per bit, disabled input, and reset recovery");
        $finish;
    end
endmodule
