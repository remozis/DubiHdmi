// One pixel per clock. Fixed compile-time mode parameters; the selected
// clock must be supplied by the platform. x/y include blanking periods.
module video_timing #(
    parameter int H_ACTIVE = 1920, H_FRONT = 88, H_SYNC = 44, H_BACK = 148,
    parameter int V_ACTIVE = 1080, V_FRONT = 4, V_SYNC = 5, V_BACK = 36,
    parameter bit H_POSITIVE = 1'b1, V_POSITIVE = 1'b1
) (
    input  logic        pixel_clk,
    input  logic        reset_n,
    output logic [11:0] x,
    output logic [10:0] y,
    output logic        hsync,
    output logic        vsync,
    output logic        de
);
    localparam int H_TOTAL = H_ACTIVE + H_FRONT + H_SYNC + H_BACK;
    localparam int V_TOTAL = V_ACTIVE + V_FRONT + V_SYNC + V_BACK;
    always_ff @(posedge pixel_clk) begin
        if (!reset_n) begin
            x <= '0;
            y <= '0;
        end else if (x == H_TOTAL - 1) begin
            x <= '0;
            if (y == V_TOTAL - 1)
                y <= '0;
            else
                y <= y + 1'b1;
        end else begin
            x <= x + 1'b1;
        end
    end

    always_comb begin
        de = reset_n && x < H_ACTIVE && y < V_ACTIVE;
        hsync = (reset_n && x >= H_ACTIVE + H_FRONT &&
            x < H_ACTIVE + H_FRONT + H_SYNC) ? H_POSITIVE : !H_POSITIVE;
        vsync = (reset_n && y >= V_ACTIVE + V_FRONT &&
            y < V_ACTIVE + V_FRONT + V_SYNC) ? V_POSITIVE : !V_POSITIVE;
    end
endmodule
