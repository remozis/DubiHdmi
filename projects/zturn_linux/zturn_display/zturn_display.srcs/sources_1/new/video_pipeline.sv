`timescale 1ns / 1ps

module video_pipeline (
    input  logic        pixel_clk,
    input  logic        reset,

    output logic        hsync,
    output logic        vsync,
    output logic        de,
    output logic [23:0] rgb
);

    logic [11:0] x;
    logic [10:0] y;

    video_timing u_timing (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .x(x),
        .y(y),
        .hsync(hsync),
        .vsync(vsync),
        .de(de)
    );

    video_pattern u_pattern (
        .x(x),
        .de(de),
        .rgb(rgb)
    );

endmodule