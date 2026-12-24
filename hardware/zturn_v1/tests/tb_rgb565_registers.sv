`timescale 1ns/1ps
module tb_rgb565_registers;
    logic pixel_clk = 0, reset_n = 1;
    logic [23:0] rgb = '0;
    logic hsync = 0, vsync = 0, de = 0;
    logic [15:0] lcd_data;
    logic lcd_hsync, lcd_vsync, lcd_de;
    always #5 pixel_clk = ~pixel_clk;
    rgb565_registers dut (.*);
    logic [15:0] old_data;
    logic old_hsync, old_vsync, old_de;
    rgb565_registers #(.VSYNC_POSITIVE(1'b0)) old_mode (
        .pixel_clk(pixel_clk), .reset_n(reset_n), .rgb(rgb),
        .hsync(hsync), .vsync(vsync), .de(de),
        .lcd_data(old_data), .lcd_hsync(old_hsync), .lcd_vsync(old_vsync), .lcd_de(old_de)
    );

    task automatic input_and_check(input logic [23:0] value,
                                   input logic h, v, enabled,
                                   input logic [15:0] expected);
        @(negedge pixel_clk);
        rgb = value;
        hsync = h;
        vsync = v;
        de = enabled;
        @(posedge pixel_clk);
        #1;
        if ({lcd_data, lcd_hsync, lcd_vsync, lcd_de} !== {expected, h, v, enabled})
            $fatal(1, "RGB565 mismatch: RGB %h -> %h (expected %h)", value, lcd_data, expected);
        if ({old_data, old_hsync, old_vsync, old_de} !== {expected, h, v, enabled})
            $fatal(1, "Reference-mode output mismatch");
    endtask

    initial begin
        #1 reset_n = 0;
        #1;
        if ({lcd_data, lcd_hsync, lcd_vsync, lcd_de} !== '0)
            $fatal(1, "Asynchronous blanking failed");
        if ({old_data, old_hsync, old_vsync, old_de} !== {16'h0000, 1'b0, 1'b1, 1'b0})
            $fatal(1, "Reference-mode idle VSYNC must be high");
        @(negedge pixel_clk);
        reset_n = 1;
        input_and_check(24'hffffff, 0, 0, 1, 16'hffff);
        input_and_check(24'hff0000, 1, 0, 1, 16'hf800);
        input_and_check(24'h00ff00, 0, 1, 1, 16'h07e0);
        input_and_check(24'h0000ff, 1, 1, 1, 16'h001f);
        input_and_check(24'h123456, 1, 0, 1, 16'h11aa);
        input_and_check(24'hffffff, 0, 1, 0, 16'h0000);
        input_and_check(24'hffffff, 1, 1, 1, 16'hffff);
        // Loss of lock blanks outputs without requiring another clock edge.
        #1 reset_n = 0;
        #1;
        if ({lcd_data, lcd_hsync, lcd_vsync, lcd_de} !== '0)
            $fatal(1, "Mid-stream asynchronous blanking failed");
        if ({old_data, old_hsync, old_vsync, old_de} !== {16'h0000, 1'b0, 1'b1, 1'b0})
            $fatal(1, "Reference-mode asynchronous blanking failed");
        $display("PASS: RGB565 registered data/control and reset blanking");
        $finish;
    end
endmodule
