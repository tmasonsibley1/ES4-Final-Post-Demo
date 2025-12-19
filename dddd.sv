module dddd (
     input logic [6:0] A,
     output logic [6:0] seg1, seg0
);

     logic [3:0] lowBCD;
     logic [6:3] highBCD;
     logic[12:0] tensplace;

     //copy and paste directly from lab
     // Do the math to split up the digits. Input `count` is 7 bit unsigned
     assign lowBCD = A % 4'd10; // Low digit result is 4 bit unsigned
     // Multiply by 52. Intermediate term is 13 bit unsigned
     assign tensplace = A * 6'd52;
     // Divide by 512 (2ˆ9). High digit result is 4 bit unsigned
     assign highBCD = tensplace[13:9];

     decoder right(lowBCD, seg0); //use other module to decode this horseshit
     decoder left(highBCD, seg1);


endmodule
