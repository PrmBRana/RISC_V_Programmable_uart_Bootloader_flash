`timescale 1ns/1ps
`default_nettype none

module uart_bootloader (
    input  wire       clk,
    input  wire       reset,
    input  wire [7:0] rx_data,
    input  wire       rx_valid,

    output reg  [7:0] tx_data,
    output reg        tx_start,

    output reg        mem_we,
    output reg [7:0]  mem_addr,
    output reg [31:0] mem_wdata
);

    // ==========================================
    // CONSTANTS
    // ==========================================
    localparam HANDSHAKE_BYTE = 8'h25;
    localparam ACK  = 8'h55;
    localparam NACK = 8'hFF;

    // ==========================================
    // INTERNAL SIGNALS
    // ==========================================
    reg handshake_done;

    reg [1:0]  byte_count;          // 0..3
    reg [31:0] buffer0, buffer1;
    reg buffer_full0, buffer_full1;
    reg buffer_sel;

    reg [7:0] addr_count;

    // detect rising edge of rx_valid
    reg rx_valid_d;
    wire rx_strobe = rx_valid & ~rx_valid_d;
    always @(posedge clk or posedge reset)
        if (reset) rx_valid_d <= 0;
        else       rx_valid_d <= rx_valid;

    // ==========================================
    // MAIN LOGIC
    // ==========================================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tx_data        <= 0;
            tx_start       <= 0;
            mem_we         <= 0;
            mem_addr       <= 0;
            mem_wdata      <= 0;

            handshake_done <= 0;

            buffer0        <= 0;
            buffer1        <= 0;
            buffer_full0   <= 0;
            buffer_full1   <= 0;
            buffer_sel     <= 0;
            byte_count     <= 0;
            addr_count     <= 0;
        end else begin
            

            // ==========================================
            // HANDSHAKE
            // ==========================================
            if (!handshake_done && rx_strobe) begin
                if (rx_data == HANDSHAKE_BYTE) begin
                    tx_data        <= ACK;
                    tx_start       <= 1;
                    handshake_done <= 1;
                    byte_count     <= 0;   // reset buffer index
                end else begin
                    tx_data  <= NACK;
                    tx_start <= 1;
                end
            end

            // ==========================================
            // BUFFER FILLING (after handshake)
            // ==========================================
            else if (handshake_done && rx_strobe) begin

                if (buffer_sel == 0 && !buffer_full0) begin
                    case (byte_count)
                        2'd0: buffer0[7:0] <= rx_data;
                        2'd1: buffer0[15:8] <= rx_data;
                        2'd2: buffer0[23: 16] <= rx_data;
                        2'd3: buffer0[ 31: 24] <= rx_data;
                    endcase

                    if (byte_count == 2'd3)
                        buffer_full0 <= 1;
                end else if (buffer_sel == 1 && !buffer_full1) begin
                    case (byte_count)
                        2'd0: buffer1[7:0] <= rx_data;
                        2'd1: buffer1[15:8] <= rx_data;
                        2'd2: buffer1[23: 16] <= rx_data;
                        2'd3: buffer1[ 31: 24] <= rx_data;
                    endcase

                    if (byte_count == 2'd3)
                        buffer_full1 <= 1;
                end

                // byte counter increment
                if (byte_count == 2'd3) begin
                    byte_count <= 0;
                    buffer_sel <= ~buffer_sel;  // switch buffer
                end else begin
                    byte_count <= byte_count + 1;
                end
            end

            // ==========================================
            // MEMORY WRITE
            // ==========================================
            if (buffer_full0) begin
                mem_wdata <= buffer0;
                mem_addr  <= addr_count;
                mem_we    <= 1;
                addr_count <= addr_count + 1;

                buffer0      <= 0;
                buffer_full0 <= 0;
            end else if (buffer_full1) begin
                mem_wdata <= buffer1;
                mem_addr  <= addr_count;
                mem_we    <= 1;
                addr_count <= addr_count + 1;

                buffer1      <= 0;
                buffer_full1 <= 0;
            end else begin
                mem_we <= 0;
            end
        end
    end

endmodule
