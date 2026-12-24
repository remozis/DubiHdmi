`timescale 1ns / 1ps

module zturn_display (
    inout wire [53:0] FIXED_IO_0_mio,
    inout wire        FIXED_IO_0_ps_clk,
    inout wire        FIXED_IO_0_ps_porb,
    inout wire        FIXED_IO_0_ps_srstb,

    input logic [3:0] sw_n,

    output logic led_red_n,
    output logic led_green_n,
    output logic led_blue_n,

    output wire [15:0] LCD_DATA,
    output wire        LCD_HSYNC,
    output wire        LCD_VSYNC,
    output wire        LCD_DE,
    output wire        LCD_PCLK,

    inout wire I2C0_SCL,
    inout wire I2C0_SDA
);

    wire pixel_clk;
    wire pixel_locked;

    // I2C EMIO signals.
    wire i2c_scl_i;
    wire i2c_scl_o;
    wire i2c_scl_t;

    wire i2c_sda_i;
    wire i2c_sda_o;
    wire i2c_sda_t;

    // Processing system and clock generation.
    zturn_ps_sv u_ps (
        .FIXED_IO_0_mio     (FIXED_IO_0_mio),
        .FIXED_IO_0_ps_clk  (FIXED_IO_0_ps_clk),
        .FIXED_IO_0_ps_porb (FIXED_IO_0_ps_porb),
        .FIXED_IO_0_ps_srstb(FIXED_IO_0_ps_srstb),

        .pixel_clk         (pixel_clk),
        .pixel_locked      (pixel_locked),

        .IIC_0_0_scl_i     (i2c_scl_i),
        .IIC_0_0_scl_o     (i2c_scl_o),
        .IIC_0_0_scl_t     (i2c_scl_t),

        .IIC_0_0_sda_i     (i2c_sda_i),
        .IIC_0_0_sda_o     (i2c_sda_o),
        .IIC_0_0_sda_t     (i2c_sda_t)
    );

    // Open-drain I2C clock buffer.
    IOBUF u_i2c_scl (
        .I (1'b0),
        .O (i2c_scl_i),
        .T (i2c_scl_t | i2c_scl_o),
        .IO(I2C0_SCL)
    );

    // Open-drain I2C data buffer.
    IOBUF u_i2c_sda (
        .I (1'b0),
        .O (i2c_sda_i),
        .T (i2c_sda_t | i2c_sda_o),
        .IO(I2C0_SDA)
    );

    // Reset: asynchronous assertion,
    // synchronous deassertion.
    (* ASYNC_REG = "TRUE" *)
    logic [1:0] reset_sync = 2'b11;

    always_ff @(posedge pixel_clk
                or negedge pixel_locked) begin
        if (!pixel_locked)
            reset_sync <= 2'b11;
        else
            reset_sync <= {reset_sync[0], 1'b0};
    end

    wire pixel_reset = reset_sync[1];

    // Clock heartbeat counter.
    logic [26:0] heartbeat = '0;

    always_ff @(posedge pixel_clk) begin
        if (pixel_reset)
            heartbeat <= '0;
        else
            heartbeat <= heartbeat + 1'b1;
    end

    // Active-low RGB LED outputs.
    assign led_red_n   = pixel_locked;
    assign led_green_n = !pixel_locked;
    assign led_blue_n  = pixel_reset | !heartbeat[26];

    // Internal video signals.
    wire [23:0] rgb;
    wire hsync;
    wire vsync;
    wire de;

    // Platform-independent video pipeline.
    video_pipeline u_video (
        .pixel_clk(pixel_clk),
        .reset    (pixel_reset),
        .hsync    (hsync),
        .vsync    (vsync),
        .de       (de),
        .rgb      (rgb)
    );

    // Z-turn-specific physical video interface.
    zt_video_out u_video_out (
        .pixel_clk(pixel_clk),
        .reset    (pixel_reset),
        .rgb      (rgb),
        .hsync    (hsync),
        .vsync    (vsync),
        .de       (de),
        .lcd_data (LCD_DATA),
        .lcd_hsync(LCD_HSYNC),
        .lcd_vsync(LCD_VSYNC),
        .lcd_de   (LCD_DE),
        .lcd_pclk (LCD_PCLK)
    );

endmodule