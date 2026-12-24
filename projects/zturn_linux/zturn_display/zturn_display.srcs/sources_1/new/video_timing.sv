`timescale 1ns / 1ps

module video_timing (
    input  logic        pixel_clk,
    input  logic        reset,

    output logic [11:0] x,
    output logic [10:0] y,

    output logic        hsync,
    output logic        vsync,
    output logic        de
);

    // Horizontal timing
    localparam int H_ACTIVE = 1920;
    localparam int H_FRONT  = 48;
    localparam int H_SYNC   = 32;
    localparam int H_BACK   = 80;
    localparam int H_TOTAL  =
        H_ACTIVE + H_FRONT + H_SYNC + H_BACK;

    // Vertical timing
    localparam int V_ACTIVE = 1200;
    localparam int V_FRONT  = 3;
    localparam int V_SYNC   = 6;
    localparam int V_BACK   = 26;
    localparam int V_TOTAL  =
        V_ACTIVE + V_FRONT + V_SYNC + V_BACK;

    // Raster counters
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            x <= 0;
            y <= 0;
        end else if (x == H_TOTAL - 1) begin
            x <= 0;

            if (y == V_TOTAL - 1)
                y <= 0;
            else
                y <= y + 1'b1;
        end else begin
            x <= x + 1'b1;
        end
    end

    // Positive horizontal synchronization
    assign hsync = !reset &&
        (x >= H_ACTIVE + H_FRONT) &&
        (x <  H_ACTIVE + H_FRONT + H_SYNC);

    // Negative vertical synchronization
    assign vsync = reset ||
         !((y >= V_ACTIVE + V_FRONT) &&
           (y < V_ACTIVE + V_FRONT + V_SYNC));

    // Data enable: visible pixels
    assign de = !reset &&
        (x < H_ACTIVE) &&
        (y < V_ACTIVE);

endmodule