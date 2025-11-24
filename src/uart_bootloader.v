`timescale 1ns/1ps
`default_nettype none

module uart_bootloader (
    input  wire       clk,
    input  wire       reset,      // active-high reset
    input  wire [7:0] rx_data,
    input  wire       rx_valid,
    output reg  [7:0] tx_data,
    output reg        tx_start
);
    localparam ACK  = 8'h55;
    localparam NACK = 8'hFF;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tx_data  <= 8'd0;
            tx_start <= 1'b0;
        end else if (rx_valid) begin
            if (rx_data == 8'd37) begin
                tx_data <= ACK;   // handshake success
            end else begin
                tx_data <= NACK;  // handshake fail
            end
            tx_start <= 1'b1;
        end else begin
            tx_start <= 1'b0;
        end
    end

endmodule
