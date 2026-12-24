// Logical RGB888 pixels, not a physical transmitter bus encoding.
module color_bars (
    input  logic [11:0] x,
    input  logic        de,
    output logic [23:0] rgb
);
    always_comb begin
        if (!de)          rgb = 24'h000000;
        else if (x < 240) rgb = 24'hffffff; // white
        else if (x < 480) rgb = 24'hffff00; // yellow
        else if (x < 720) rgb = 24'h00ffff; // cyan
        else if (x < 960) rgb = 24'h00ff00; // green
        else if (x <1200) rgb = 24'hff00ff; // magenta
        else if (x <1440) rgb = 24'hff0000; // red
        else if (x <1680) rgb = 24'h0000ff; // blue
        else              rgb = 24'h000000; // black
    end
endmodule
