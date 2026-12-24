`timescale 1ns / 1ps

module video_pipeline_tb;

    logic pixel_clk = 0;
    logic reset = 1;

    logic hsync;
    logic vsync;
    logic de;
    logic [23:0] rgb;

    int x;
    int y;

    logic expected_de;
    logic [23:0] expected_rgb;

    always #3.247 pixel_clk = ~pixel_clk;

    video_pipeline dut (
        .pixel_clk(pixel_clk),
        .reset(reset),
        .hsync(hsync),
        .vsync(vsync),
        .de(de),
        .rgb(rgb)
    );

    initial begin

        repeat (4) @(negedge pixel_clk);
        reset = 0;

        for (int i = 0; i < 2568800; i++) begin

            #0.001;

            x = i % 2080;
            y = i / 2080;

            expected_de = (x < 1920) && (y < 1200);

            if (!expected_de)
                expected_rgb = 24'h000000;
            else begin
                case (x / 240)
                    0: expected_rgb = 24'hFFFFFF;
                    1: expected_rgb = 24'hFFFF00;
                    2: expected_rgb = 24'h00FFFF;
                    3: expected_rgb = 24'h00FF00;
                    4: expected_rgb = 24'hFF00FF;
                    5: expected_rgb = 24'hFF0000;
                    6: expected_rgb = 24'h0000FF;
                    7: expected_rgb = 24'h000000;
                    default: expected_rgb = 0;
                endcase
            end

            if (de !== expected_de)
                $fatal(1, "Invalid DE at (%0d,%0d)", x, y);

            if (hsync !== ((x >= 1968) && (x < 2000)))
                $fatal(1, "Invalid HSYNC");

            if (vsync !== !((y >= 1203) && (y < 1209)))
                $fatal(1, "Invalid VSYNC");

            if (rgb !== expected_rgb)
                $fatal(1, "Invalid RGB at (%0d,%0d)", x, y);

            @(negedge pixel_clk);

        end

        $display("PASS: Video pipeline verified");
        $display("All 2568800 pixel periods checked");

        $finish;

    end

endmodule