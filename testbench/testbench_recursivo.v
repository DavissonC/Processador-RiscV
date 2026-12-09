`timescale 1ns/1ps

module testbench_recursivo;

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

    integer i;
    integer ciclos = 0;
    integer passou = 0;
    integer falhou = 0;

    always #5 clk = ~clk;

    assign Instr = ROM[PC[12:2]];

    riscvsingle cpu(
        .clk(clk),
        .reset(reset),
        .PC(PC),
        .Instr(Instr),
        .MemWrite(MemWrite),
        .ALUResult(ALUResult),
        .WriteData(WriteData),
        .ReadData(ReadData),
        .Ecall(Ecall),
        .Ebreak(Ebreak)
    );

    dmem dm(
        .clk(clk),
        .we(MemWrite),
        .funct3(Instr[14:12]),
        .a(ALUResult),
        .wd(WriteData),
        .rd(ReadData)
    );

    task verificar_reg;
        input [4:0] numero;
        input [31:0] esperado;
        input [8*32-1:0] nome;
        begin
            if (cpu.dp.rf.rf[numero] === esperado) begin
                $display("[PASSOU] %0s", nome);
                passou = passou + 1;
            end else begin
                $display("[FALHOU] %0s: esperado=%0d (%h) obtido=%0d (%h)",
                         nome, esperado, esperado, cpu.dp.rf.rf[numero], cpu.dp.rf.rf[numero]);
                falhou = falhou + 1;
            end
        end
    endtask

    initial begin
        for (i = 0; i < 2048; i = i + 1)
            ROM[i] = 32'h00000013; // NOP

        // Vetor inicial na RAM[0..5] para Bubble Sort: [30, 10, 50, 20, 40, 5]
        dm.RAM[0] = 32'd30;
        dm.RAM[1] = 32'd10;
        dm.RAM[2] = 32'd50;
        dm.RAM[3] = 32'd20;
        dm.RAM[4] = 32'd40;
        dm.RAM[5] = 32'd5;

        // main:
        ROM[0]  = 32'h40000113; // addi x2, x0, 1024 (sp = 1024)
        ROM[1]  = 32'h00a00513; // addi x10, x0, 10  (a0 = 10)
        ROM[2]  = 32'h044000ef; // jal  x1, +68      (chama soma em ROM[19])
        ROM[3]  = 32'h00050913; // addi x18, x10, 0  (x18 = soma(10) = 55)
        ROM[4]  = 32'h00700513; // addi x10, x0, 7   (a0 = 7)
        ROM[5]  = 32'h068000ef; // jal  x1, +104     (chama fib em ROM[31])

        // Bubble Sort em RAM[0..5] (n = 6)
        ROM[6]  = 32'h00500a93; // addi x21, x0, 5   (i = 5)
        ROM[7]  = 32'h00000b13; // addi x22, x0, 0   (j = 0)
        ROM[8]  = 32'h002b1b93; // slli x23, x22, 2  (addr = j * 4)
        ROM[9]  = 32'h000bac03; // lw   x24, 0(x23)
        ROM[10] = 32'h004bac83; // lw   x25, 4(x23)
        ROM[11] = 32'h018cd663; // bge  x25, x24, +12
        ROM[12] = 32'h019ba023; // sw   x25, 0(x23)
        ROM[13] = 32'h018ba223; // sw   x24, 4(x23)
        ROM[14] = 32'h001b0b13; // addi x22, x22, 1
        ROM[15] = 32'hff5b42e3; // blt  x22, x21, -28
        ROM[16] = 32'hfffa8a93; // addi x21, x21, -1
        ROM[17] = 32'hfc0a9ce3; // bne  x21, x0, -40
        ROM[18] = 32'h00100073; // ebreak

        // soma(a0): retorna a0 + soma(a0 - 1), soma(0) = 0
        ROM[19] = 32'h00051463; // bne  x10, x0, +8
        ROM[20] = 32'h00008067; // jalr x0, 0(x1)
        ROM[21] = 32'hff810113; // addi x2, x2, -8
        ROM[22] = 32'h00112223; // sw   x1, 4(x2)
        ROM[23] = 32'h00a12023; // sw   x10, 0(x2)
        ROM[24] = 32'hfff50513; // addi x10, x10, -1
        ROM[25] = 32'hfe9ff0ef; // jal  x1, -24
        ROM[26] = 32'h00012283; // lw   x5, 0(x2)
        ROM[27] = 32'h00550533; // add  x10, x10, x5
        ROM[28] = 32'h00412083; // lw   x1, 4(x2)
        ROM[29] = 32'h00810113; // addi x2, x2, 8
        ROM[30] = 32'h00008067; // jalr x0, 0(x1)

        // fib(a0): retorna fib(a0 - 1) + fib(a0 - 2), fib(0)=0, fib(1)=1
        ROM[31] = 32'h00100293; // addi x5, x0, 1
        ROM[32] = 32'h02a2dc63; // bge  x5, x10, +56 (se 1 >= a0, retorna a0)
        ROM[33] = 32'hff410113; // addi x2, x2, -12
        ROM[34] = 32'h00112423; // sw   x1, 8(x2)
        ROM[35] = 32'h00a12223; // sw   x10, 4(x2)
        ROM[36] = 32'hfff50513; // addi x10, x10, -1
        ROM[37] = 32'hfe9ff0ef; // jal  x1, -24
        ROM[38] = 32'h00a12023; // sw   x10, 0(x2)
        ROM[39] = 32'h00412503; // lw   x10, 4(x2)
        ROM[40] = 32'hffe50513; // addi x10, x10, -2
        ROM[41] = 32'hfd9ff0ef; // jal  x1, -40
        ROM[42] = 32'h00012283; // lw   x5, 0(x2)
        ROM[43] = 32'h00550533; // add  x10, x10, x5
        ROM[44] = 32'h00812083; // lw   x1, 8(x2)
        ROM[45] = 32'h00c10113; // addi x2, x2, 12
        ROM[46] = 32'h00008067; // jalr x0, 0(x1)

        #1 reset = 1;
        #11 reset = 0;

        while (!Ebreak && ciclos < 5000) begin
            @(posedge clk);
            #1;
            ciclos = ciclos + 1;
        end

        $display("");
        $display("==============================================");
        $display("     TESTES DE FUNCOES RECURSIVAS - RV32I");
        $display("==============================================");
        $display("Ciclos executados: %0d", ciclos);

        verificar_reg(18, 32'd55,   "Soma recursiva soma(10) = 55");
        verificar_reg(10, 32'd13,   "Fibonacci recursivo fib(7) = 13");
        verificar_reg(2,  32'd1024, "Ponteiro de pilha (sp) restaurado");

        if (dm.RAM[0] === 32'd5  && dm.RAM[1] === 32'd10 &&
            dm.RAM[2] === 32'd20 && dm.RAM[3] === 32'd30 &&
            dm.RAM[4] === 32'd40 && dm.RAM[5] === 32'd50) begin
            $display("[PASSOU] Bubble Sort [5, 10, 20, 30, 40, 50]");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] Bubble Sort: [%0d, %0d, %0d, %0d, %0d, %0d]",
                     dm.RAM[0], dm.RAM[1], dm.RAM[2], dm.RAM[3], dm.RAM[4], dm.RAM[5]);
            falhou = falhou + 1;
        end

        $display("----------------------------------------------");
        $display("TOTAL: %0d testes | PASSOU: %0d | FALHOU: %0d",
                 passou + falhou, passou, falhou);
        $display("==============================================");
        $finish;
    end

endmodule
