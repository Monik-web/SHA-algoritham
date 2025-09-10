`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.09.2025 20:56:48
// Design Name: 
// Module Name: SHA_tb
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

module tb;
  logic clk, reset, start;
  logic [511:0] block;
  logic [255:0] digest;
  logic done;

  sha256_core uut(.clk(clk), .reset(reset), .start(start),
                  .block(block), .digest(digest), .done(done));

  always #5 clk = ~clk;

  initial begin
    clk = 0; reset = 1; start = 0; block = 0;
    #20 reset = 0;

    // "abc" padded block (512-bit)
    block = 512'h61626380000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000018;

    #10 start = 1;
    #10 start = 0;

    wait(done);
    $display("Digest = %h", digest);

    if (digest == 256'hba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad)
      $display("Test Passed!");
    else
      $display("Test Failed!");

    #20 $finish;
  end
endmodule
