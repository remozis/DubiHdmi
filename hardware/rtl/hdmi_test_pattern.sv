// Logical RGB888 raster generator. Compile-time select between the 1080p60
// baseline and the previously exercised 1920x1200 reduced-blanking mode.
module hdmi_test_pattern #(
    parameter bit MODE_1200 = 1'b0
) (
    input  logic        pixel_clk,
    input  logic        reset_n,
    output logic        hsync,
    output logic        vsync,
    output logic        de,
    output logic [23:0] rgb
);
    logic [11:0] x;
    logic [10:0] y;
    generate
        if (MODE_1200) begin : g_1200
            video_timing #(
                .H_ACTIVE(1920), .H_FRONT(48), .H_SYNC(32), .H_BACK(80),
                .V_ACTIVE(1200), .V_FRONT(3), .V_SYNC(6), .V_BACK(26),
                .H_POSITIVE(1'b1), .V_POSITIVE(1'b0)
            ) timing (
                .pixel_clk(pixel_clk), .reset_n(reset_n), .x(x), .y(y),
                .hsync(hsync), .vsync(vsync), .de(de)
            );
        end else begin : g_1080
            video_timing_1080p60 timing (
                .pixel_clk(pixel_clk), .reset_n(reset_n), .x(x), .y(y),
                .hsync(hsync), .vsync(vsync), .de(de)
            );
        end
    endgenerate
    color_bars pattern (.x(x), .de(de), .rgb(rgb));
endmodule
