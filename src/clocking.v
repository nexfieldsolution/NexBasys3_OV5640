// Clock generation: 100MHz -> 50MHz, 25MHz
// Uses Artix-7 MMCME2_BASE primitive directly (no Vivado IP needed)
module clocking (
    input  CLK_100,
    output CLK_50,
    output CLK_25
);
    wire clkfb;
    wire clk50_buf, clk25_buf;

    MMCME2_BASE #(
        .CLKIN1_PERIOD  (10.0),   // 100 MHz input
        .CLKFBOUT_MULT_F(10.0),   // VCO = 1000 MHz
        .CLKOUT0_DIVIDE_F(20.0),  // 1000/20 = 50 MHz
        .CLKOUT1_DIVIDE  (40),    // 1000/40 = 25 MHz
        .DIVCLK_DIVIDE   (1)
    ) mmcm_inst (
        .CLKIN1   (CLK_100),
        .CLKFBIN  (clkfb),
        .CLKFBOUT (clkfb),
        .CLKOUT0  (clk50_buf),
        .CLKOUT1  (clk25_buf),
        .PWRDWN   (1'b0),
        .RST      (1'b0)
    );

    BUFG buf50 (.I(clk50_buf), .O(CLK_50));
    BUFG buf25 (.I(clk25_buf), .O(CLK_25));

endmodule
