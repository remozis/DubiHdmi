// Z-turn parallel video output: launch all data and control together.
module rgb565_registers #(parameter bit VSYNC_POSITIVE = 1'b1) (
    input  logic        pixel_clk,
    input  logic        reset_n,
    input  logic [23:0] rgb,
    input  logic        hsync, vsync, de,
    output logic [15:0] lcd_data,
    output logic        lcd_hsync, lcd_vsync, lcd_de
);
    // Active-low reset blanks the bus if pixel-clock lock is lost.
    // HSYNC is positive for both supported modes; VSYNC idle is mode-dependent.
    always_ff @(posedge pixel_clk or negedge reset_n) begin
        if (!reset_n) begin
            lcd_data  <= 16'h0000;
            lcd_hsync <= 1'b0;
            lcd_vsync <= !VSYNC_POSITIVE;
            lcd_de    <= 1'b0;
        end else begin
            lcd_data  <= de ? {rgb[23:19], rgb[15:10], rgb[7:3]} : 16'h0000;
            lcd_hsync <= hsync;
            lcd_vsync <= vsync;
            lcd_de    <= de;
        end
    end
endmodule
