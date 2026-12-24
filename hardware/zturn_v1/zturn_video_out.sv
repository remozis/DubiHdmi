// Registered RGB565 plus an inverted-phase forwarded pixel clock.
// The transmitter is intended to sample on the rising LCD_PCLK edge,
// half a pixel period after data is launched. Confirm on actual hardware.
module zturn_video_out #(parameter bit VSYNC_POSITIVE = 1'b1) (
    input  wire        pixel_clk,
    input  wire        reset_n,
    input  wire [23:0] rgb,
    input  wire        hsync, vsync, de,
    output wire [15:0] lcd_data,
    output wire        lcd_hsync, lcd_vsync, lcd_de, lcd_pclk
);
    rgb565_registers #(.VSYNC_POSITIVE(VSYNC_POSITIVE)) u_registers (
        .pixel_clk(pixel_clk), .reset_n(reset_n), .rgb(rgb),
        .hsync(hsync), .vsync(vsync), .de(de), .lcd_data(lcd_data),
        .lcd_hsync(lcd_hsync), .lcd_vsync(lcd_vsync), .lcd_de(lcd_de)
    );

    ODDR #(.DDR_CLK_EDGE("SAME_EDGE"), .INIT(1'b0), .SRTYPE("SYNC"))
        u_pclk_oddr (
            .C(pixel_clk), .CE(1'b1), .D1(1'b0), .D2(1'b1),
            .R(1'b0), .S(1'b0), .Q(lcd_pclk)
        );
endmodule
