module wave_gen(
	input logic clk,                 // 24MHz system clock
	input logic [6:0] note0,         // Voice 0 note
	input logic [6:0] note1,         // Voice 1 note
	input logic note0_on,            // Voice 0 on/off
	input logic note1_on,            // Voice 1 on/off
	input logic [6:0] vel,           // Velocity input
	output logic i2s_bclk,           // I2S bit clock
	output logic i2s_lrclk,          // I2S left/right clock
	output logic i2s_data            // I2S serial data
);


	logic [3:0] bclk_divider;  //i2S BCLK divider
	logic [5:0] bit_counter;   //i2S bit counter
	logic [15:0] sample_value; // Final sample value to output
	
	// Phase accumulators for 2 voices
	logic [15:0] phase0, phase1;
	logic [15:0] phase_inc0, phase_inc1;
	
	// LUTs for each voice
	waveLUT lut0 (.note(note0), .phase_increment(phase_inc0));
	waveLUT lut1 (.note(note1), .phase_increment(phase_inc1));
	
	// Generate BCLK
	always_ff @(posedge clk) begin
		bclk_divider <= bclk_divider + 1;
	end
	
	assign i2s_bclk = bclk_divider[2];
	
	logic [17:0] mixed;
	logic [15:0] final_sample;	
	logic [23:0] amplitude;
	
	// Generate audio sample
	always_ff @(posedge i2s_bclk) begin
		bit_counter <= bit_counter + 1;
		
		if (bit_counter == 0) begin
			// Update phases
			//more on this in documentation
			if (note0_on) phase0 <= phase0 + phase_inc0;
			else phase0 <= 16'd0;
			
			if (note1_on) phase1 <= phase1 + phase_inc1;
			else phase1 <= 16'd0;
			
			// Mix voices - simple addition
			mixed = 18'd0;
			if (note0_on)
				mixed = mixed + (phase0[15] ? 18'd16384 : 18'd49152);
			if (note1_on)
				mixed = mixed + (phase1[15] ? 18'd16384 : 18'd49152);

			final_sample = mixed[15:0];
			
			//scale by how hard you press key
			amplitude <= final_sample * vel;
			sample_value <= amplitude[23:7];
		end
		
		// Shift out data
		//this mostly came from online documentation on I2S
		if (bit_counter < 32)
			i2s_data <= sample_value[15 - bit_counter[4:0]];
		else
			i2s_data <= sample_value[15 - (bit_counter[4:0] - 16)];
	end
	
	assign i2s_lrclk = bit_counter[5];

endmodule

