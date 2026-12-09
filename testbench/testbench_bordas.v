`timescale 1ns/1ps

module testbench_bordas;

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
    integer passou;
    integer falhou;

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
            if (numero == 0) begin
                if (32'b0 === esperado) begin
                    $display("[PASSOU] %0s", nome);
                    passou = passou + 1;
                end else begin
                    $display("[FALHOU] %0s: esperado=%h obtido=00000000", nome, esperado);
                    falhou = falhou + 1;
                end
            end else if (cpu.dp.rf.rf[numero] === esperado) begin
                $display("[PASSOU] %0s", nome);
                passou = passou + 1;
            end else begin
                $display("[FALHOU] %0s: esperado=%h obtido=%h",
                         nome, esperado, cpu.dp.rf.rf[numero]);
                falhou = falhou + 1;
            end
        end
    endtask

    initial begin
        passou = 0;
        falhou = 0;

        for (i = 0; i < 2048; i = i + 1)
            ROM[i] = 32'h00000013; // NOP

        // 1. Overflow e Wrap-around: 0x7FFFFFFF + 1 = 0x80000000; 0xFFFFFFFF + 1 = 0
        ROM[0]  = 32'h800000b7; // lui x1, 0x80000 (0x80000000)
        ROM[1]  = 32'hfff08093; // addi x1, x1, -1 (0x7FFFFFFF)
        ROM[2]  = 32'h00108113; // addi x2, x1, 1  (0x80000000)
        ROM[3]  = 32'hfff00193; // addi x3, x0, -1 (0xFFFFFFFF)
        ROM[4]  = 32'h00118213; // addi x4, x3, 1  (0x00000000)

        // 2. Signed vs Unsigned: -1 (0xFFFFFFFF) vs 1
        ROM[5]  = 32'h00100293; // addi x5, x0, 1
        ROM[6]  = 32'h0051a333; // slt  x6, x3, x5 (-1 < 1 signed = 1)
        ROM[7]  = 32'h0051b3b3; // sltu x7, x3, x5 (0xFFFFFFFF < 1 unsigned = 0)

        // 3. SRA vs SRL e mascara de 5 bits (shamt = 33 -> 1)
        ROM[8]  = 32'h40115413; // srai x8, x2, 1  (0x80000000 >>> 1 = 0xC0000000)
        ROM[9]  = 32'h00115493; // srli x9, x2, 1  (0x80000000 >> 1  = 0x40000000)
        ROM[10] = 32'h02100513; // addi x10, x0, 33
        ROM[11] = 32'h00a295b3; // sll  x11, x5, x10 (1 << (33 & 31) = 2)

        // 4. x0 como destino em LUI, ADD, JAL
        ROM[12] = 32'h12345037; // lui x0, 0x12345
        ROM[13] = 32'h00510033; // add x0, x2, x5
        ROM[14] = 32'h0040006f; // jal x0, +4 (PC=0x38 -> 0x3C)

        // 5. Acesso sub-word em offsets nao alinhados (+1, +2, +3)
        ROM[15] = 32'h0aa00613; // addi x12, x0, 0xAA
        ROM[16] = 32'h00c000a3; // sb x12, 1(x0) (byte 1 = 0xAA)
        ROM[17] = 32'h00100683; // lb x13, 1(x0) (0xFFFFFFAA)
        ROM[18] = 32'h00104703; // lbu x14, 1(x0) (0x000000AA)

        // 6. BLTU nao tomado (-1 >= 1 unsigned) e loop com offset negativo (BNE)
        ROM[19] = 32'h0051e463; // bltu x3, x5, +8 (nao deve tomar)
        ROM[20] = 32'h00300793; // addi x15, x0, 3 (contador = 3)
        ROM[21] = 32'hfff78793; // addi x15, x15, -1 (loop)
        ROM[22] = 32'hfe079ee3; // bne x15, x0, -4 (volta para ROM[21])

        // 7. JALR com rs1 == rd (jalr x16, 0(x16))
        ROM[23] = 32'h06400813; // addi x16, x0, 100 (ROM[25] = 0x64)
        ROM[24] = 32'h00080867; // jalr x16, 0(x16) (salta para 100, x16 = 0x64)

        // 8. Little-endian: sw 0x11223344 em addr 8 e 4 leituras lbu
        ROM[25] = 32'h112238b7; // lui x17, 0x11223
        ROM[26] = 32'h34488893; // addi x17, x17, 0x344 (x17 = 0x11223344)
        ROM[27] = 32'h01102423; // sw x17, 8(x0)
        ROM[28] = 32'h00804903; // lbu x18, 8(x0)  = 0x44
        ROM[29] = 32'h00904983; // lbu x19, 9(x0)  = 0x33
        ROM[30] = 32'h00a04a03; // lbu x20, 10(x0) = 0x22
        ROM[31] = 32'h00b04a83; // lbu x21, 11(x0) = 0x11
        ROM[32] = 32'h00100073; // ebreak (ROM[32], PC = 132)

        #1 reset = 1;
        #11 reset = 0;

        // ROM[0..20]=21; loop=6; ROM[23..24]=2; ROM[25..31]=7 -> 36 instr
        repeat (36) @(posedge clk);
        #1;

        $display("");
        $display("==============================================");
        $display("     TESTES DE BORDA E PEGADINHAS - RV32I");
        $display("==============================================");

        verificar_reg(2,  32'h80000000, "Overflow signed 0x7FFFFFFF+1");
        verificar_reg(4,  32'h00000000, "Wrap-around 0xFFFFFFFF+1");
        verificar_reg(6,  32'd1,        "SLT signed (-1 < 1)");
        verificar_reg(7,  32'd0,        "SLTU unsigned (0xFFFFFFFF < 1)");
        verificar_reg(8,  32'hC0000000, "SRAI preserva bit de sinal");
        verificar_reg(9,  32'h40000000, "SRLI preenche com zero");
        verificar_reg(11, 32'd2,        "SLL mascara shamt 5 bits");
        verificar_reg(0,  32'd0,        "x0 imutavel apos LUI/ADD/JAL");
        verificar_reg(13, 32'hFFFFFFAA, "LB offset +1 signed");
        verificar_reg(14, 32'h000000AA, "LBU offset +1 unsigned");
        verificar_reg(15, 32'd0,        "Loop BNE offset negativo");
        verificar_reg(16, 32'd100,      "JALR rs1==rd link PC+4");
        verificar_reg(18, 32'h00000044, "Little-endian byte 0 (0x44)");
        verificar_reg(19, 32'h00000033, "Little-endian byte 1 (0x33)");
        verificar_reg(20, 32'h00000022, "Little-endian byte 2 (0x22)");
        verificar_reg(21, 32'h00000011, "Little-endian byte 3 (0x11)");

        if (PC === 32'd128 && Ebreak === 1'b1 && Ecall === 1'b0) begin
            $display("[PASSOU] JALR alvo e EBREAK ativo");
            passou = passou + 1;
        end else begin
            $display("[FALHOU] JALR/EBREAK: PC=%0d Ebreak=%b Ecall=%b", PC, Ebreak, Ecall);
            falhou = falhou + 1;
        end

        $display("----------------------------------------------");
        $display("TOTAL: %0d testes | PASSOU: %0d | FALHOU: %0d",
                 passou + falhou, passou, falhou);
        $display("==============================================");
        $finish;
    end

endmodule
