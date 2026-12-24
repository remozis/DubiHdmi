// Portable raster generator. Physical I/O, clocking and transmitter
// initialization are intentionally delegated to the board integration.
module hdmi_test_pattern (
    input  logic        pixel_clk,
    input  logic        reset_n,
    output logic        hsync,
    output logic        vsync,
    output logic        de,
    output logic [23:0] rgb
);
    logic [11:0] x;
    logic [10:0] y;

    video_timing_1080p60 timing (
        .pixel_clk(pixel_clk), .reset_n(reset_n),
        .x(x), .y(y), .hsync(hsync), .vsync(vsync), .de(de)
    );
    color_bars pattern (.x(x), .de(de), .rgb(rgb));
endmodule
