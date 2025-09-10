`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.09.2025 20:54:05
// Design Name: 
// Module Name: Top_level
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`timescale 1ns/1ps

module sha256_core (
    input  logic         clk,
    input  logic         reset,
    input  logic         start,
    input  logic [511:0] block,    // 512-bit input message block
    output logic [255:0] digest,   // 256-bit hash output
    output logic         done
);

    // ------------------------------------------------------------
    // Initial Hash Values (FIPS 180-4)
    // ------------------------------------------------------------
    localparam logic [31:0] H0_INIT = 32'h6a09e667;
    localparam logic [31:0] H1_INIT = 32'hbb67ae85;
    localparam logic [31:0] H2_INIT = 32'h3c6ef372;
    localparam logic [31:0] H3_INIT = 32'ha54ff53a;
    localparam logic [31:0] H4_INIT = 32'h510e527f;
    localparam logic [31:0] H5_INIT = 32'h9b05688c;
    localparam logic [31:0] H6_INIT = 32'h1f83d9ab;
    localparam logic [31:0] H7_INIT = 32'h5be0cd19;

    // ------------------------------------------------------------
    // Round Constants (K)
    // ------------------------------------------------------------
    logic [31:0] K [0:63];
    initial begin
        K[00]=32'h428a2f98; K[01]=32'h71374491; K[02]=32'hb5c0fbcf; K[03]=32'he9b5dba5;
        K[04]=32'h3956c25b; K[05]=32'h59f111f1; K[06]=32'h923f82a4; K[07]=32'hab1c5ed5;
        K[08]=32'hd807aa98; K[09]=32'h12835b01; K[10]=32'h243185be; K[11]=32'h550c7dc3;
        K[12]=32'h72be5d74; K[13]=32'h80deb1fe; K[14]=32'h9bdc06a7; K[15]=32'hc19bf174;
        K[16]=32'he49b69c1; K[17]=32'hefbe4786; K[18]=32'h0fc19dc6; K[19]=32'h240ca1cc;
        K[20]=32'h2de92c6f; K[21]=32'h4a7484aa; K[22]=32'h5cb0a9dc; K[23]=32'h76f988da;
        K[24]=32'h983e5152; K[25]=32'ha831c66d; K[26]=32'hb00327c8; K[27]=32'hbf597fc7;
        K[28]=32'hc6e00bf3; K[29]=32'hd5a79147; K[30]=32'h06ca6351; K[31]=32'h14292967;
        K[32]=32'h27b70a85; K[33]=32'h2e1b2138; K[34]=32'h4d2c6dfc; K[35]=32'h53380d13;
        K[36]=32'h650a7354; K[37]=32'h766a0abb; K[38]=32'h81c2c92e; K[39]=32'h92722c85;
        K[40]=32'ha2bfe8a1; K[41]=32'ha81a664b; K[42]=32'hc24b8b70; K[43]=32'hc76c51a3;
        K[44]=32'hd192e819; K[45]=32'hd6990624; K[46]=32'hf40e3585; K[47]=32'h106aa070;
        K[48]=32'h19a4c116; K[49]=32'h1e376c08; K[50]=32'h2748774c; K[51]=32'h34b0bcb5;
        K[52]=32'h391c0cb3; K[53]=32'h4ed8aa4a; K[54]=32'h5b9cca4f; K[55]=32'h682e6ff3;
        K[56]=32'h748f82ee; K[57]=32'h78a5636f; K[58]=32'h84c87814; K[59]=32'h8cc70208;
        K[60]=32'h90befffa; K[61]=32'ha4506ceb; K[62]=32'hbef9a3f7; K[63]=32'hc67178f2;
    end

    // ------------------------------------------------------------
    // Functions (Ch, Maj, Σ, σ)
    // ------------------------------------------------------------
    function automatic logic [31:0] ROTR(input logic [31:0] x, input int n);
        ROTR = (x >> n) | (x << (32-n));
    endfunction

    function automatic logic [31:0] Ch(input logic [31:0] x, y, z);
        Ch = (x & y) ^ (~x & z);
    endfunction

    function automatic logic [31:0] Maj(input logic [31:0] x, y, z);
        Maj = (x & y) ^ (x & z) ^ (y & z);
    endfunction

    function automatic logic [31:0] Sig0(input logic [31:0] x);
        Sig0 = ROTR(x,2) ^ ROTR(x,13) ^ ROTR(x,22);
    endfunction

    function automatic logic [31:0] Sig1(input logic [31:0] x);
        Sig1 = ROTR(x,6) ^ ROTR(x,11) ^ ROTR(x,25);
    endfunction

    function automatic logic [31:0] sig0(input logic [31:0] x);
        sig0 = ROTR(x,7) ^ ROTR(x,18) ^ (x >> 3);
    endfunction

    function automatic logic [31:0] sig1(input logic [31:0] x);
        sig1 = ROTR(x,17) ^ ROTR(x,19) ^ (x >> 10);
    endfunction

    // ------------------------------------------------------------
    // Internal state
    // ------------------------------------------------------------
    typedef enum logic [1:0] {S_IDLE, S_RUN, S_DONE} state_t;
    state_t state;

    logic [31:0] a,b,c,d,e,f,g,h;
    logic [31:0] H [0:7];
    logic [31:0] W [0:63];
    int round;

    // ------------------------------------------------------------
    // Control
    // ------------------------------------------------------------
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= S_IDLE;
            done  <= 0;
            digest <= 0;
        end else begin
            case(state)
                S_IDLE: begin
                    done <= 0;
                    if (start) begin
                        // load initial hash
                        H[0]=H0_INIT; H[1]=H1_INIT; H[2]=H2_INIT; H[3]=H3_INIT;
                        H[4]=H4_INIT; H[5]=H5_INIT; H[6]=H6_INIT; H[7]=H7_INIT;
                        // prepare message schedule
                        for (int i=0; i<16; i++) begin
                            W[i] = block[511 - i*32 -: 32];
                        end
                        for (int i=16; i<64; i++) begin
                            W[i] = sig1(W[i-2]) + W[i-7] + sig0(W[i-15]) + W[i-16];
                        end
                        // init working vars
                        a=H[0]; b=H[1]; c=H[2]; d=H[3];
                        e=H[4]; f=H[5]; g=H[6]; h=H[7];
                        round=0;
                        state <= S_RUN;
                    end
                end

                S_RUN: begin
                    logic [31:0] T1, T2;
                    T1 = h + Sig1(e) + Ch(e,f,g) + K[round] + W[round];
                    T2 = Sig0(a) + Maj(a,b,c);
                    h=g; g=f; f=e; e=d+T1;
                    d=c; c=b; b=a; a=T1+T2;

                    round <= round + 1;
                    if (round == 63) begin
                        // complete
                        H[0]=H[0]+a; H[1]=H[1]+b; H[2]=H[2]+c; H[3]=H[3]+d;
                        H[4]=H[4]+e; H[5]=H[5]+f; H[6]=H[6]+g; H[7]=H[7]+h;
                        digest = {H[0],H[1],H[2],H[3],H[4],H[5],H[6],H[7]};
                        done <= 1;
                        state <= S_DONE;
                    end
                end

                S_DONE: begin
                    // wait for reset
                end
            endcase
        end
    end
endmodule


    // Outputs
    assign o_ready = (state == DONE);
    assign o_digest = {H0_reg, H1_reg, H2_reg, H3_reg, H4_reg, H5_reg, H6_reg, H7_reg};

endmodule

`default_nettype wire

