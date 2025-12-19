module uart_rd 
#(
    parameter WORD_SIZE = 30, // 30 DATA bits total (not including start/stop)
              PULSE_WIDTH = 768 // 24 MHz / 31250 baud
)
(
    input  logic clk,
    input  logic rst_n,
    input  logic rx_in,
    output logic rx_valid,
    output logic [29:0] rx_data,
    output logic [7:0] key_byte,
    output logic rx_onoff,
    output logic [6:0] vel_byte
);

    // =========================
    // State machine
    // =========================
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} statetype;
    statetype state;

    logic [9:0] clk_count; // Clock counter for bit timing
    logic [4:0] data_cnt;
    logic rx_valid_reg;

    // rx_valid pulses high when data is ready
    assign rx_valid = rx_valid_reg;

    // key byte extraction
    assign key_byte = {rx_data[18], rx_data[17], rx_data[16], rx_data[15], rx_data[14], rx_data[13], rx_data[12], rx_data[11]};

	//velocity byte extraction
    assign vel_byte = {rx_data[27], rx_data[26], rx_data[25], rx_data[24],rx_data[23], rx_data[22], rx_data[21]};

	//on and off byte extraction
    logic [3:0] onoff_byte;
    assign onoff_byte = {rx_data[7], rx_data[6], rx_data[5], rx_data[4]};

	assign rx_onoff = (onoff_byte == 4'b1001) ? 1'b1 : 1'b0; //the "decider"

	// store only data when were in data state and in middle of signal
    logic store_enable;
    assign store_enable = (state == DATA) && (clk_count == PULSE_WIDTH - 1);

	// FSM
	// finite state machine has 4 states: IDLE, START, DATA, STOP
    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state        <= IDLE;
            rx_data      <= '0;
            data_cnt     <= '0;
            clk_count    <= '0;
            rx_valid_reg <= 1'b0;
        end else begin
            case (state)

                // Default state (waiting)
                IDLE: begin
                    rx_valid_reg <= 1'b0;
                    if (rx_in == 1'b0) begin
                        state <= START;          //set the state to start when we detect signal
                        clk_count <= 0;          //start counting clock cycles
                    end
                end

                // first state (begin)
                START: begin
                    if (clk_count == (PULSE_WIDTH/2)-1) begin //we want to measure in the middle of the bit for stability
                        state <= DATA;                        //set state to data to collect our prize!
                        clk_count <= 0;
                    end else begin
                        clk_count <= clk_count + 1;           //keep counting until we are halfway through pulse
                    end
                end

                // second state (data collection)
                DATA: begin
                    if (clk_count == PULSE_WIDTH - 1) begin //we are offset to middle of bit
                        clk_count <= 0;                     //set clock to 0 for reference

                        if (store_enable) begin              
                            rx_data[data_cnt] <= rx_in;     //Collect our prize! the data bits!
                            data_cnt <= data_cnt + 1;       
                        end

                        if (data_cnt == WORD_SIZE - 1) begin //stop collecting if we have all 30 bits
                            state    <= STOP;
                            data_cnt <= 0;
                        end
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

                // -------------------------
                STOP: begin
                    if (clk_count == PULSE_WIDTH - 1) begin //stop waiting for stop bit
                        state        <= IDLE;
                        clk_count    <= 0;
                        rx_valid_reg <= 1'b1;
                    end else begin
                        clk_count <= clk_count + 1;
                    end
                end

            endcase
        end
    end

endmodule
