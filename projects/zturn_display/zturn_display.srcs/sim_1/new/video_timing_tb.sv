`timescale 1ns / 1ps

module video_timing_tb;

    logic pixel_clk = 0;
    logic reset = 1;

    logic [11:0] x;
    logic [10:0] y;

    logic hsync;
    logic vsync;
    logic de;

    int active_pixels = 0;
    int hsync_cycles  = 0;
    int vsync_cycles  = 0;

    int expected_x;
    int expected_y;

    // Approximately 154 MHz
    always #3.247 pixel_clk = ~pixel_clk;

    // Device under test
    video_timing dut (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .x(x),
        .y(y),
        .hsync(hsync),
        .vsync(vsync),
        .de(de)
    );

    initial begin

        repeat (4) @(negedge pixel_clk);
        reset = 0;

        // Verify every pixel clock in one frame
        for (int i = 0; i < 2568800; i++) begin

            #0.001;

            expected_x = i % 2080;
            expected_y = i / 2080;

            if (x !== expected_x || y !== expected_y)
                $fatal(1, "Invalid pixel coordinates");

            if (hsync !==
                ((expected_x >= 1968) &&
                 (expected_x < 2000)))
                $fatal(1, "Invalid HSYNC");

            if (vsync !==
                !((expected_y >= 1203) &&
                  (expected_y < 1209)))
                $fatal(1, "Invalid VSYNC");

            if (de !==
                ((expected_x < 1920) &&
                 (expected_y < 1200)))
                $fatal(1, "Invalid data enable");

            if (de)
                active_pixels++;

            if (hsync)
                hsync_cycles++;

            if (!vsync)
                vsync_cycles++;

            @(negedge pixel_clk);

        end

        #0.001;

        if (x !== 0 || y !== 0)
            $fatal(1, "Frame did not wrap correctly");

        if (active_pixels != 2304000)
            $fatal(1, "Incorrect active pixel count");

        if (hsync_cycles != 39520)
            $fatal(1, "Incorrect HSYNC count");

        if (vsync_cycles != 12480)
            $fatal(1, "Incorrect VSYNC count");

        $display("Active pixels: %0d", active_pixels);
        $display("HSYNC cycles:  %0d", hsync_cycles);
        $display("VSYNC cycles:  %0d", vsync_cycles);

        $display("PASS: Video timing verified");

        $finish;

    end

endmodule