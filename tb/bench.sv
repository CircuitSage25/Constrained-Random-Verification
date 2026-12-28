`timescale 1ns/1ps
class alu_item;
    rand bit [3:0] op;
    bit [3:0] required;
    constraint close_bins { if (required < 12) op == required; }
    rand bit [7:0] a, b;
    constraint supported { op inside {[0:11]}; }
    // Keep random shifts canonical. Directed cases also exercise wraparound.
    constraint shift_range { if (op inside {[6:8]}) b < 8; }
    constraint nontrivial { a != b; }
endclass

module bench;
    logic [3:0] op;
    logic [7:0] a,b,result;
    logic carry,overflow,negative,zero,illegal;
    alu #(.W(8)) dut(.*);
    int fd, random_hits[0:11], samples;
    bit inject;
    byte unsigned edges[0:5] = '{0,1,127,128,254,255};

    task automatic check(input logic [3:0] code, input byte unsigned x,y);
        int sx, sy, math, ux, uy;
        logic [7:0] expected;
        bit ov, c, invalid;
        op=code;
        a=x;
        b=y;
        #1;
        ux=int'(x);
        uy=int'(y);
        sx=ux>=128 ? ux-256 : ux;
        sy=uy>=128 ? uy-256 : uy;
        c=0;
        invalid=0;
        math=0;
        case (code)
            0: begin math=sx+sy; c=(ux+uy)>255; end
            1: begin math=sx-sy; c=ux>=uy; end
            2: math=ux & uy;
            3: math=ux | uy;
            4: math=ux ^ uy;
            5: math=255-ux;
            6: math=ux * (1 << (uy%8));
            7: math=ux / (1 << (uy%8));
            8: math=sx >>> (uy%8);
            9: math=sx<sy ? 1 : 0;
            10: math=ux<uy ? 1 : 0;
            11: math=255-(ux | uy);
            default: invalid=1;
        endcase
        expected=math[7:0];
        ov=(code<=1) && (math < -128 || math > 127);
        if ({result,carry,overflow ^ (inject && samples==0),negative,zero,illegal} !==
            {expected,c,ov,expected[7],expected==0,invalid})
            $fatal(1,"ALU mismatch sample=%0d op=%h a=%h b=%h expected=%h got=%h flags=%b",
                   samples,code,x,y,expected,result,{carry,overflow,negative,zero,illegal});
        $fdisplay(fd,"%0d,%h,%h,%h,%h,%b",samples,code,x,y,result,
                  {carry,overflow,negative,zero,illegal});
        samples++;
    endtask

    initial begin
        alu_item item;
        item=new;
        inject=$test$plusargs("CORRUPT");
        $dumpfile("build/trace.vcd");
        $dumpvars(0,bench);
        fd=$fopen("build/vectors.csv","w");
        if (fd==0) $fatal(1,"cannot create vector log");
        $fdisplay(fd,"index,op,a,b,result,cvnzi");
        for (int k=0;k<16;k++)
            foreach (edges[i]) foreach (edges[j])
                check(k[3:0],edges[i],edges[j]);
        for (int k=0; k<512; k++) begin
            item.required = k<12 ? k[3:0] : 4'hf;
            if (item.randomize()==0) $fatal(1,"constraint solve failed");
            if ((k<12 && item.op!=k[3:0]) || item.op>=12 || item.a==item.b ||
                (item.op>=6 && item.op<=8 && item.b>7)) $fatal(1,"constraint violation");
            random_hits[item.op]++;
            check(item.op,item.a,item.b);
            if (samples<=579)
                $display("TRACE index=%0d op=%h a=%h b=%h result=%h",samples-1,op,a,b,result);
        end
        foreach (random_hits[i])
            if (random_hits[i]==0) $fatal(1,"missing random opcode %0d",i);
        $fclose(fd);
        $display("PASS 576 directed | 512 constrained | 12 random opcodes | 5 flags checked");
        $finish;
    end
endmodule
