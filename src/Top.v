`timescale 1ns / 1ps
`default_nettype none

module Top (
    input  wire clk,
    input  wire reset,
    input  wire rx,
    output wire tx
);

    // ==============================
    // UART wires
    // ==============================
    wire [7:0] uart_rx_data;
    wire       uart_rx_ready;
    wire [7:0] boot_tx_data;
    wire       boot_tx_start;
    wire       uart_tx_busy;

    // Bootloader <-> Memory wires
    wire        Write_enable;
    wire [7:0]  mem_addr;
    wire [31:0] mem_wdata;
    wire [31:0] mem_rdata;

    // ==============================
    // UART module
    // ==============================
    uart_Tx_fixed #(
        .CLK_FREQ(50_000_000),
        .BAUD_RATE(115_200),
        .OVERSAMPLE(16)
    ) uart_inst (
        .clk(clk),
        .reset(reset),
        // Transmitter
        .tx_Start(boot_tx_start),
        .tx_Data(boot_tx_data),
        .tx(tx),
        .tx_busy(uart_tx_busy),
        // Receiver
        .rx(rx),
        .rx_Data(uart_rx_data),
        .rx_ready(uart_rx_ready)
    );

    // ==============================
    // Bootloader module
    // ==============================
    uart_bootloader boot_inst (
        .clk(clk),
        .reset(reset),
        .rx_data(uart_rx_data),
        .rx_valid(uart_rx_ready),
        .tx_data(boot_tx_data),
        .tx_start(boot_tx_start),
        .mem_we(Write_enable),
        .mem_addr(mem_addr),
        .mem_wdata(mem_wdata)
    );

    //===============================
    // 1KB 32-bit flipflop memory
    //===============================
    mem1KB_32bit flipflop(
        .clk(clk),
        .reset(reset),
        .we(Write_enable),
        .addr(mem_addr),    // connect to bootloader
        .wdata(mem_wdata),  // connect to bootloader
        .rdata(mem_rdata)   // optional, for reading
    );

endmodule
