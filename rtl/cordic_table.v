// Turn size for each CORDIC step, where 32768 means 180 degrees.
// Same numbers as ANGLES in model/model_CORDIC.py.
module cordic_table (
    input  wire [3:0]  k,
    output wire [15:0] turn
);
    assign turn =
        k == 0  ? 16'd8192 :
        k == 1  ? 16'd4836 :
        k == 2  ? 16'd2555 :
        k == 3  ? 16'd1297 :
        k == 4  ? 16'd651 :
        k == 5  ? 16'd326 :
        k == 6  ? 16'd163 :
        k == 7  ? 16'd81 :
        k == 8  ? 16'd41 :
        k == 9  ? 16'd20 :
        k == 10 ? 16'd10 :
        k == 11 ? 16'd5 :
        k == 12 ? 16'd3 :
        k == 13 ? 16'd1 :
                  16'd0;
endmodule
