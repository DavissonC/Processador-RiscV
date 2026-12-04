module system(
    input clk,
    input reset,
    output [31:0] PC,
    output Ecall
);

    wire [31:0] Instr;
    wire [31:0] ReadData;
    wire [31:0] ALUResult;
    wire [31:0] WriteData;
    wire MemWrite;

    imem im(
        .a(PC),
        .rd(Instr)
    );

    riscvsingle cpu(
        .clk(clk),
        .reset(reset),
        .PC(PC),
        .Instr(Instr),
        .MemWrite(MemWrite),
        .ALUResult(ALUResult),
        .WriteData(WriteData),
        .ReadData(ReadData),
        .Ecall(Ecall)
    );

    dmem dm(
        .clk(clk),
        .we(MemWrite),
        .funct3(Instr[14:12]),
        .a(ALUResult),
        .wd(WriteData),
        .rd(ReadData)
    );

endmodule