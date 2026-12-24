`timescale 1ns/1ps
module tb_hdmi_test_pattern_1200;
    logic pixel_clk = 0;
    logic reset_n = 0;
    logic hsync, vsync, de;
    logic [23:0] rgb;
    // Check cycle counts, not clock synthesizer accuracy.
    always #5 pixel_clk = ~pixel_clk;
    hdmi_test_pattern #(.MODE_1200(1'b1)) dut (.*);

    function automatic logic [23:0] expected_rgb(input int x, input bit active);
        if (!active) return 24'h000000;
        case (x / 240)
            0: return 24'hffffff;
            1: return 24'hffff00;
            2: return 24'h00ffff;
            3: return 24'h00ff00;
            4: return 24'hff00ff;
            5: return 24'hff0000;
            6: return 24'h0000ff;
            7: return 24'h000000;
            default: return 24'hxxxxxx;
        endcase
    endfunction

    task automatic check_pixel(input int n);
        int x, y;
        bit active, h, v;
        x = n % 2080;
        y = (n / 2080) % 1235;
        active = (x < 1920 && y < 1200);
        h = (x >= 1968 && x < 2000);
        v = !(y >= 1203 && y < 1209);
        if (de !== active || hsync !== h || vsync !== v ||
            rgb !== expected_rgb(x, active) ||
            dut.x !== x[11:0] || dut.y !== y[10:0])
            $fatal(1, "Pixel mismatch at n=%0d x=%0d y=%0d", n, x, y);
    endtask

    initial begin
        repeat (3) @(negedge pixel_clk);
        if ({hsync, vsync, de, rgb} !== {1'b0, 1'b1, 1'b0, 24'h000000}) $fatal(1, "Reset not blank");
        reset_n = 1;
        #1;
        // Entire frame, including every porch and the next frame's start.
        for (int n = 0; n < 2080 * 1235 + 100; n++) begin
            check_pixel(n);
            @(negedge pixel_clk);
        end
        reset_n = 0;
        #1;
        if ({hsync, vsync, de, rgb} !== {1'b0, 1'b1, 1'b0, 24'h000000}) $fatal(1, "Mid-frame reset not blank");
        repeat (2) @(negedge pixel_clk);
        reset_n = 1;
        #1;
        check_pixel(0);
        $display("PASS: 1920x1200 raster, all pixel colors and syncs, frame wrap and reset");
        $finish;
    end
endmodule
