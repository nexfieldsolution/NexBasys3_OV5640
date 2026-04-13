`timescale 1ns / 1ps

module top_level(
    input        clk100,
    input        btnc,           // reset / restart config
    input        btnu,           // brightness up
    input        btnd,           // brightness down

    // VGA output
    output [3:0] vga_r,
    output [3:0] vga_g,
    output [3:0] vga_b,
    output       vga_hsync,
    output       vga_vsync,

    // OV5640 camera
    input        ov5640_pclk,
    output       ov5640_xclk,
    input        ov5640_vsync,
    input        ov5640_href,
    input  [7:0] ov5640_data,
    inout        ov5640_sioc,
    inout        ov5640_siod,
    output       ov5640_pwdn,
    output       ov5640_reset,

    output       led_btn,          // LD0: ON normally, OFF while done
    output       led_cam,          // LD1: ON = camera vsync detected
    output       led_err           // LD15: ON = I2C NACK error
);

    wire clk_25, clk_50;
    wire config_done;

    assign led_btn = btnc ? 1'b0 : ~config_done;

    // ----------------------------------------------------------
    // Camera Active Detection
    // 26비트 카운터: 2^26 / 25MHz = ~2.68초 타임아웃
    // (2-stage LUT PLL 전환 시 vsync 중단 시간 감안)
    // ----------------------------------------------------------
    reg vsync_s1 = 0, vsync_s2 = 0, vsync_s3 = 0;
    always @(posedge clk_25) begin
        vsync_s1 <= ov5640_vsync;
        vsync_s2 <= vsync_s1;
        vsync_s3 <= vsync_s2;
    end
    wire vsync_posedge = vsync_s2 & ~vsync_s3;

    reg [25:0] cam_timeout = 26'd0;
    always @(posedge clk_25) begin
        if (vsync_posedge)
            cam_timeout <= 26'd0;
        else if (cam_timeout[25] == 1'b0)
            cam_timeout <= cam_timeout + 1;
    end
    wire camera_active = ~cam_timeout[25];
    assign led_cam = camera_active;

    assign ov5640_xclk  = clk_25;
    assign ov5640_pwdn  = 1'b0;
    assign ov5640_reset = 1'b1;

    // Clock generation
    clocking u_clocking (
        .CLK_100 (clk100),
        .CLK_50  (clk_50),
        .CLK_25  (clk_25)
    );

    // ----------------------------------------------------------
    // 밝기 조절: BTNU(올림) / BTND(내림)
    // 20ms 디바운스, bright_level 0~7 (기본값 3 = 정상)
    // ----------------------------------------------------------
    // BTNU debounce
    reg [1:0]  btnu_sync = 2'd0;
    reg [19:0] btnu_cnt  = 20'd0;
    reg        btnu_prev = 1'b0;
    always @(posedge clk_25) begin
        btnu_sync <= {btnu_sync[0], btnu};
        btnu_cnt  <= btnu_sync[1] ? (btnu_cnt == 20'd499999 ? btnu_cnt : btnu_cnt + 1) : 20'd0;
        btnu_prev <= (btnu_cnt == 20'd499999);
    end
    wire btnu_pulse = (btnu_cnt == 20'd499999) & ~btnu_prev;

    // BTND debounce
    reg [1:0]  btnd_sync = 2'd0;
    reg [19:0] btnd_cnt  = 20'd0;
    reg        btnd_prev = 1'b0;
    always @(posedge clk_25) begin
        btnd_sync <= {btnd_sync[0], btnd};
        btnd_cnt  <= btnd_sync[1] ? (btnd_cnt == 20'd499999 ? btnd_cnt : btnd_cnt + 1) : 20'd0;
        btnd_prev <= (btnd_cnt == 20'd499999);
    end
    wire btnd_pulse = (btnd_cnt == 20'd499999) & ~btnd_prev;

    // bright_level 카운터
    reg [2:0] bright_level = 3'd3;  // 기본값 3 = 정상 (×1)
    always @(posedge clk_25) begin
        if      (btnu_pulse && bright_level < 3'd7) bright_level <= bright_level + 1'b1;
        else if (btnd_pulse && bright_level > 3'd0) bright_level <= bright_level - 1'b1;
    end

    // ----------------------------------------------------------
    // I2C Configuration
    // ----------------------------------------------------------
    wire [9:0]  lut_index;
    wire [31:0] lut_data;
    i2c_config u_i2c_config (
        .rst            (btnc),
        .clk            (clk_25),
        .clk_div_cnt    (16'd63),   // SCL ≈ 100KHz
        .i2c_addr_2byte (1'b1),
        .lut_index      (lut_index),
        .lut_dev_addr   (lut_data[31:24]),
        .lut_reg_addr   (lut_data[23:8]),
        .lut_reg_data   (lut_data[7:0]),
        .error          (led_err),
        .done           (config_done),
        .i2c_scl        (ov5640_sioc),
        .i2c_sda        (ov5640_siod)
    );
    lut_ov5640_rgb565_1280_720 u_lut (
        .lut_index      (lut_index),
        .lut_data       (lut_data)
    );

    // Camera Capture
    wire [18:0] wr_addr;
    wire [11:0] wr_data;
    wire        wren;

    ov5640_capture u_capture (
        .pclk  (ov5640_pclk),
        .vsync (ov5640_vsync),
        .href  (ov5640_href),
        .d     (ov5640_data),
        .addr  (wr_addr),
        .dout  (wr_data),
        .we    (wren)
    );

    // Frame Buffer (BRAM) — 320x240 = 76800 pixels
    wire [18:0] rd_addr;
    wire [11:0] rd_data;

    frame_buffer u_frame_buffer (
        .clka  (ov5640_pclk),
        .wea   (wren),
        .addra (wr_addr[16:0]),
        .dina  (wr_data),
        .clkb  (clk_25),
        .addrb (rd_addr[16:0]),
        .doutb (rd_data)
    );

    // VGA Controller
    vga u_vga (
        .clk25         (clk_25),
        .vga_red       (vga_r),
        .vga_green     (vga_g),
        .vga_blue      (vga_b),
        .vga_hsync     (vga_hsync),
        .vga_vsync     (vga_vsync),
        .frame_addr    (rd_addr),
        .frame_pixel   (rd_data),
        .camera_active (camera_active)
    );

endmodule
