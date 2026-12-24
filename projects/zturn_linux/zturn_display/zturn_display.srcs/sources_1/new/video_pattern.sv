`timescale 1ns / 1ps

module video_pattern (
    input  logic [11:0] x,
    input  logic        de,

    output logic [23:0] rgb
);

    always_comb begin

        if (!de)
            rgb = 24'h000000;
        else if (x < 240)
            rgb = 24'hFFFFFF; // White
        else if (x < 480)
            rgb = 24'hFFFF00; // Yellow
        else if (x < 720)
            rgb = 24'h00FFFF; // Cyan
        else if (x < 960)
            rgb = 24'h00FF00; // Green
        else if (x < 1200)
            rgb = 24'hFF00FF; // Magenta
        else if (x < 1440)
            rgb = 24'hFF0000; // Red
        else if (x < 1680)
            rgb = 24'h0000FF; // Blue
        else
            rgb = 24'h000000; // Black

    end

endmodule