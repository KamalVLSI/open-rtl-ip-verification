`timescale 1ns/1ps

module ibex_branch_tb;
    logic clk = 0;
    logic rst_n = 0;
    logic [31:0] instruction;
    logic [31:0] pc = 32'h0001_0000;
    logic fetch_valid = 1;
    wire taken;
    wire [31:0] target;
    integer displacement;
    integer checked = 0;

    always #5 clk = ~clk;

    ibex_branch_predict dut (
        .clk_i(clk), .rst_ni(rst_n), .fetch_rdata_i(instruction),
        .fetch_pc_i(pc), .fetch_valid_i(fetch_valid),
        .predict_branch_taken_o(taken), .predict_branch_pc_o(target)
    );

    function automatic logic [31:0] beq(input logic [12:0] offset);
        return {offset[12], offset[10:5], 5'd2, 5'd1, 3'b000,
                offset[4:1], offset[11], 7'h63};
    endfunction

    function automatic logic [31:0] jal(input logic [20:0] offset);
        return {offset[20], offset[10:1], offset[11], offset[19:12], 5'd1, 7'h6f};
    endfunction

    function automatic logic [31:0] c_beqz(input logic [8:0] offset);
        return {16'b0, 3'b110, offset[8], offset[4:3], 3'b001,
                offset[7:6], offset[2:1], offset[5], 2'b01};
    endfunction

    function automatic logic [31:0] c_j(input logic [11:0] offset);
        return {16'b0, 3'b101, offset[11], offset[4], offset[9:8], offset[10],
                offset[6], offset[7], offset[3:1], offset[5], 2'b01};
    endfunction

    task automatic check_prediction(input logic [31:0] word,
                                    input int offset, input bit expect_taken);
        logic [31:0] expected_target;
        instruction = word;
        expected_target = pc + offset;
        #1;
        if (taken !== expect_taken || (expect_taken && target !== expected_target)) begin
            $fatal(1, "word %h offset %0d: taken=%b target=%h, expected taken=%b target=%h",
                   word, offset, taken, target, expect_taken, expected_target);
        end
        checked = checked + 1;
    endtask

    initial begin
        instruction = 32'h0000_0013;
        repeat (2) @(negedge clk);
        rst_n = 1;

        for (displacement = -4096; displacement < 4096; displacement += 2)
            check_prediction(beq(displacement[12:0]), displacement, displacement < 0);
        for (displacement = -256; displacement < 256; displacement += 2)
            check_prediction(c_beqz(displacement[8:0]), displacement, displacement < 0);
        for (displacement = -2048; displacement < 2048; displacement += 2)
            check_prediction(c_j(displacement[11:0]), displacement, 1);

        check_prediction(jal(21'h100000), -1048576, 1);
        check_prediction(jal(21'h0ffffe), 1048574, 1);
        check_prediction(jal(21'd0), 0, 1);
        check_prediction(32'h00000013, 0, 0); // NOP
        fetch_valid = 0;
        check_prediction(jal(21'd4), 4, 0);

        $display("PASS Ibex: %0d branch/jump and fetch-valid cases", checked);
        $finish;
    end
endmodule
