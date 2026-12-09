`timescale 1ns/1ps

module testbench_prof;

    reg clk = 0;
    reg reset = 0;

    wire [31:0] PC;
    wire [31:0] Instr;
    wire MemWrite;
    wire [31:0] ALUResult;
    wire [31:0] WriteData;
    wire [31:0] ReadData;
    wire Ecall;
    wire Ebreak;

    reg [31:0] ROM [0:2047];
    integer i, ciclos, passou = 0, falhou = 0;

    always #5 clk = ~clk;
    assign Instr = ROM[PC[12:2]];

    riscvsingle cpu(
        .clk(clk), .reset(reset), .PC(PC), .Instr(Instr),
        .MemWrite(MemWrite), .ALUResult(ALUResult),
        .WriteData(WriteData), .ReadData(ReadData),
        .Ecall(Ecall), .Ebreak(Ebreak)
    );

    dmem dm(
        .clk(clk), .we(MemWrite), .funct3(Instr[14:12]),
        .a(ALUResult), .wd(WriteData), .rd(ReadData)
    );

    task init_cpu;
        begin
            for (i = 0; i < 2048; i = i + 1) begin
                ROM[i] = 32'h00000000;
                dm.RAM[i] = 32'h00000000;
            end
            for (i = 0; i < 32; i = i + 1)
                cpu.dp.rf.rf[i] = 32'h00000000;
            cpu.dp.rf.rf[2] = 32'h00003ffc; // sp
            cpu.dp.rf.rf[3] = 32'h00001800; // gp
            reset = 1;
            #10;
            reset = 0;
            ciclos = 0;
        end
    endtask

    initial begin
        $display("");
        $display("==============================================");
        $display("     VALIDACAO COM ARQUIVOS .HEX DO PROF.");
        $display("==============================================");

        // 1. exemplo.hex
        init_cpu();
        $readmemh("program/exemplo.hex", ROM);
        while (Instr !== 32'h00000000 && ciclos < 100) begin
            @(posedge clk); #1; ciclos = ciclos + 1;
        end
        if (PC === 32'h18 && cpu.dp.rf.rf[1] === 5 && cpu.dp.rf.rf[2] === 10 &&
            cpu.dp.rf.rf[3] === 15 && cpu.dp.rf.rf[4] === 32'h2000 && cpu.dp.rf.rf[5] === 15) begin
            $display("[PASSOU] exemplo.hex (PC=0x18, x1=5, x2=10, x3=15, x5=15)");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] exemplo.hex (PC=%h x3=%0d)", PC, cpu.dp.rf.rf[3]);
            falhou = falhou + 1;
        end

        // 2. ebreak.hex
        init_cpu();
        $readmemh("program/ebreak.hex", ROM);
        while (!Ebreak && ciclos < 100) begin
            @(posedge clk); #1; ciclos = ciclos + 1;
        end
        if (Ebreak && PC === 32'h04 && cpu.dp.rf.rf[8] === 42) begin
            $display("[PASSOU] ebreak.hex (PC=0x04, x8=42, Ebreak=1)");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] ebreak.hex (PC=%h x8=%0d Ebreak=%b)", PC, cpu.dp.rf.rf[8], Ebreak);
            falhou = falhou + 1;
        end

        // 3. autoteste.hex + autoteste.dados.hex
        init_cpu();
        $readmemh("program/autoteste.hex", ROM);
        $readmemh("program/autoteste.dados.hex", dm.RAM);
        while (!(Ecall && cpu.dp.rf.rf[17] === 10) && ciclos < 1000) begin
            @(posedge clk); #1; ciclos = ciclos + 1;
        end
        @(posedge clk); #1; // avanca PC apos ecall a7=10
        if (PC === 32'h3f4 && cpu.dp.rf.rf[5] === 32'h11225544 &&
            cpu.dp.rf.rf[6] === 32'hfffffff9 && cpu.dp.rf.rf[7] === 3 &&
            cpu.dp.rf.rf[28] === 32'h80000000 && cpu.dp.rf.rf[29] === 32'h55 &&
            cpu.dp.rf.rf[31] === 32'h38) begin
            $display("[PASSOU] autoteste.hex (40 instrucoes, PC=0x3f4, regs conferem)");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] autoteste.hex (PC=%h x5=%h x6=%h x28=%h x29=%h x31=%h)",
                     PC, cpu.dp.rf.rf[5], cpu.dp.rf.rf[6], cpu.dp.rf.rf[28], cpu.dp.rf.rf[29], cpu.dp.rf.rf[31]);
            falhou = falhou + 1;
        end

        // 4. fibonacci.hex + fibonacci.dados.hex
        init_cpu();
        $readmemh("program/fibonacci.hex", ROM);
        $readmemh("program/fibonacci.dados.hex", dm.RAM);
        while (!(Ecall && cpu.dp.rf.rf[17] === 10) && ciclos < 30000) begin
            @(posedge clk); #1; ciclos = ciclos + 1;
        end
        @(posedge clk); #1;
        if (PC === 32'h4c && cpu.dp.rf.rf[8] === 610 && cpu.dp.rf.rf[2] === 32'h3ffc) begin
            $display("[PASSOU] fibonacci.hex (fib(15)=610, PC=0x4c, sp=0x3ffc)");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] fibonacci.hex (PC=%h x8=%0d sp=%h)", PC, cpu.dp.rf.rf[8], cpu.dp.rf.rf[2]);
            falhou = falhou + 1;
        end

        $display("----------------------------------------------");
        $display("TOTAL: %0d testes | PASSOU: %0d | FALHOU: %0d",
                 passou + falhou, passou, falhou);
        $display("==============================================");
        $finish;
    end

endmodule
