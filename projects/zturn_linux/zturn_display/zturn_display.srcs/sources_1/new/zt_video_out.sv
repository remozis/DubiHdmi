`timescale 1ns / 1ps

module zt_video_out (
    input logic        pixel_clk,
    input logic        reset,

    input logic [23:0] rgb,
    input logic        hsync,
    input logic        vsync,
    input logic        de,

    output logic [15:0] lcd_data,
    output logic        lcd_hsync,
    output logic        lcd_vsync,
    output logic        lcd_de,
    output wire         lcd_pclk
);

    // Register the physical video outputs.
    // Convert RGB888 to RGB565.
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            lcd_data  <= 16'h0000;
            lcd_hsync <= 1'b0;
            lcd_vsync <= 1'b1;
            lcd_de    <= 1'b0;
        end else begin
            lcd_data <= {
                rgb[23:19],  // Red
                rgb[15:10],  // Green
                rgb[7:3]     // Blue
            };

            lcd_hsync <= hsync;
            lcd_vsync <= vsync;
            lcd_de    <= de;
        end
    end

    // Forward the pixel clock with inverted phase.
    // Data changes on the falling edge of LCD_PCLK.
    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) u_pclk_oddr (
        .Q (lcd_pclk),
        .C (pixel_clk),
        .CE(1'b1),
        .D1(1'b0),
        .D2(1'b1),
        .R (1'b0),
        .S (1'b0)
    );

endmodule