module ramdp #( 
	parameter WORD_SIZE = 1,
	parameter N_WORDS = 128,
	parameter ADDR_WIDTH = 7) (

	input logic clk,
	input logic [ADDR_WIDTH - 1:0] r_addr,
	output logic [WORD_SIZE - 1:0] r_data,
	input logic [ADDR_WIDTH - 1:0] w_addr,
	input logic [WORD_SIZE - 1:0] w_data,
	input logic w_enable 
);

	logic [WORD_SIZE-1:0] mem [0:N_WORDS-1];

	always @(posedge clk) begin
		if (w_enable == 1'b1) begin
			mem[w_addr] <= w_data;
		end
		r_data <= mem[r_addr];
	end
endmodule

