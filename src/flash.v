// src/flash.v
`default_nettype none
module flash (
    input wire clk, rst, erase, we,
    input wire [15:0] addr,
    input wire [7:0] wdata,
    output reg [7:0] status
);
    reg [7:0] mem[0:1023];
    integer i;
    initial for (i = 0; i < 1024; i = i + 1) mem[i] = 8'hFF;

    always @(posedge clk) begin
        if (rst) status <= 0;
        else if (erase && status == 0) status <= 1;
        else if (status > 0 && status < 100) status <= status + 1;
        else if (status == 100) status <= 8'h80;
        else if (!erase && status[7]) status <= 0;

        if (we && !erase) mem[addr] <= wdata;
    end
endmodule