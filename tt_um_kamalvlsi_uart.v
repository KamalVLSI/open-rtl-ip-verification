module tt_um_kamalvlsi_uart (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    wire ready;
    wire tx;
    wire unused = &{uio_in[7:1], 1'b0};

    uart_tx transmitter (
        .clk(clk), .rst_n(rst_n), .valid(ena && uio_in[0]), .data(ui_in),
        .ready(ready), .tx(tx)
    );

    assign uo_out = {6'b0, ena && ready, tx};
    assign uio_out = 8'b0;
    assign uio_oe = 8'b0;
endmodule
