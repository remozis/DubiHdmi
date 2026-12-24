// The 1080p60 baseline remains a named drop-in wrapper.
module video_timing_1080p60 (
    input logic pixel_clk, reset_n,
    output logic [11:0] x,
    output logic [10:0] y,
    output logic hsync, vsync, de
);
    video_timing raster (
        .pixel_clk(pixel_clk), .reset_n(reset_n),
        .x(x), .y(y), .hsync(hsync), .vsync(vsync), .de(de)
    );
endmodule
