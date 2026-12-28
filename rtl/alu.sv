`timescale 1ns/1ps

// Width is a power of two, W >= 2. Shift amounts wrap modulo W.
module alu #(parameter W=32)(
    input [W-1:0] a, b,
    input [3:0] op,
    output reg [W-1:0] result,
    output reg carry, overflow,
    output negative, zero, illegal
);
    wire [$clog2(W)-1:0] shamt = b[$clog2(W)-1:0];
    wire subtract = op == 4'h1;
    wire [W-1:0] rhs = b ^ {W{subtract}};
    wire [W:0] wide = {1'b0,a} + {1'b0,rhs} + {{W{1'b0}},subtract};
    assign zero = ~|result;
    assign negative = result[W-1];
    assign illegal = op >= 12;

    always @* begin
        carry = 0;
        overflow = 0;
        case (op)
            0,1: begin
                result = wide[W-1:0];
                carry = wide[W]; // For subtraction, 1 means no borrow.
                overflow = (a[W-1] == rhs[W-1]) && (a[W-1] != wide[W-1]);
            end
            2: result = a & b;
            3: result = a | b;
            4: result = a ^ b;
            5: result = ~a;
            6: result = a << shamt;
            7: result = a >> shamt;
            8: result = $signed(a) >>> shamt;
            9: result = {{(W-1){1'b0}},$signed(a) < $signed(b)};
            10: result = {{(W-1){1'b0}},a < b};
            11: result = ~ (a | b);
            default: result = 0;
        endcase
    end
endmodule
