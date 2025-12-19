module top(
    input  logic rst_n,
    input  logic rx_in,
    output logic M1,
    output logic [6:0] LD,
    output logic LED0, LED1,
    output logic i2s_bclk, i2s_lrclk, i2s_data
);

// we need a clock so were gonna do 24 mhz, we haven't enough power to do 48 mhz
    logic clk;

    SB_HFOSC #(
        .CLKHF_DIV("0b01") // 24 MHz (divide by 2)
    ) osc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // The remenents of the top module UART signals that I got to work
    logic        rx_valid;   // Midi data valid bit
    logic [29:0] rx_data;    // Full 30 bit midi message
    logic [7:0]  key_byte;   //Midi key value
    logic        rx_onoff;   // note on/off
    logic [6:0]  vel_byte;   //velocity byte 
    logic [6:0]  vel; 	     //velocity value

    uart_rd uart_receiver (
        .clk(clk),
        .rst_n(rst_n),
        .rx_in(rx_in),
        .rx_valid(rx_valid),
        .rx_data(rx_data),
        .key_byte(key_byte),
        .rx_onoff(rx_onoff),
        .vel_byte(vel_byte)
    );
    // =============================
    // Simple 2-voice polyphony
    // =============================
    logic [6:0] note0, note1;
    logic note0_on, note1_on;
	
    // RAM to track which notes are active
    logic [6:0] r_addr, w_addr;
    logic r_data, w_data;
    logic w_enable;
	
    // Instantiate dual-port RAM for note tracking
    ramdp #(
    	.WORD_SIZE(1),
	.N_WORDS(128),
	.ADDR_WIDTH(7)
    ) note_memory (
	.clk(clk),
	.r_addr(r_addr),
	.r_data(r_data),
	.w_addr(w_addr),
	.w_data(w_data),
	.w_enable(w_enable)
    );

    // Waveform generator sampling from sine waves
    wave_gen wave_gen(
	.clk(clk),
	.note0(note0),
	.note1(note1),
	.note0_on(note0_on),
	.note1_on(note1_on),
	.vel(vel),
	.i2s_bclk(i2s_bclk),
	.i2s_lrclk(i2s_lrclk),
	.i2s_data(i2s_data)
    );

    // =================================================================================//
    // 7-segment display signals and logic

    logic [6:0] seg1, seg0;
    logic [26:0] counter;

    // Simple counter for 7 seg display
    always_ff @(posedge clk)
        counter <= counter + 1;

    // LED controls
    assign LED0 = counter[18];
    assign LED1 = ~counter[18];

    // Display key_byte value, this comes straight from lab 5
    dddd display(key_byte[6:0], seg1, seg0);

    // AND FINALLY WE CHOOSE DISPLAY (and to my surprise it worked first try)
    assign LD = counter[18] ? seg1 : seg0;
    // =================================================================================//


    // Simple voice allocation
    assign M1 = note0_on | note1_on; // Show if any note is playing
	
    always_ff @(posedge clk) begin
        if (!rst_n) begin
	//set defaults on reset for troubleshooting
	vel <= 7'd127; // Max velocity on reset
	note0 <= 7'd60; // Middle C as default
	note1 <= 7'd64; // E4 as for note 1
	note0_on <= 1'b0;
	note1_on <= 1'b0;
	w_enable <= 1'b0;

	end else begin
		w_enable <= 1'b0; // Default
		
          	if (rx_valid) begin
			vel <= vel_byte;
			// Write to RAM
			w_addr <= key_byte[6:0];
			w_data <= rx_onoff;
			w_enable <= 1'b1;
			
			// Allocate to voice 0 or 1
			if (!note0_on) begin
				note0 <= key_byte[6:0];
				note0_on <= rx_onoff;
			end else if (!note1_on) begin
				note1 <= key_byte[6:0];
				note1_on <= rx_onoff;
			end else begin
				// Check if turning off existing note
				if (key_byte[6:0] == note0)
					note0_on <= rx_onoff;
				if (key_byte[6:0] == note1)
					note1_on <= rx_onoff;
			end
		end
          end
    end

endmodule
