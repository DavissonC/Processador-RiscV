`timescale 1ns/1ps

module testbench_alu_random;

    reg [31:0] a, b;
    reg [3:0]  op;
    wire [31:0] y;
    wire zero;

    integer i;
    integer testes = 0;
    integer erros  = 0;

    alu dut(
        .A(a),
        .B(b),
        .ALUControl(op),
        .ALUResult(y),
        .Zero(zero)
    );

    task verifica;
        input [31:0] esperado;
        input [8*24-1:0] nome;
        begin
            #1;
            testes = testes + 1;
            if (y !== esperado || zero !== (esperado == 32'b0)) begin
                erros = erros + 1;
                if (erros <= 10)
                    $display("[FALHOU] %0s: a=%h b=%h op=%b -> y=%h (esp=%h)",
                             nome, a, b, op, y, esperado);
            end
        end
    endtask

    initial begin
        // 1.000 vetores aleatorios para cada uma das 10 operacoes da ULA
        for (i = 0; i < 1000; i = i + 1) begin
            a = $urandom; b = $urandom;

            op = 4'b0000; verifica(a + b, "ADD");
            op = 4'b0001; verifica(a - b, "SUB");
            op = 4'b0010; verifica(a & b, "AND");
            op = 4'b0011; verifica(a | b, "OR");
            op = 4'b0100; verifica(a ^ b, "XOR");
            op = 4'b0101; verifica(($signed(a) < $signed(b)) ? 32'd1 : 32'd0, "SLT");
            op = 4'b0110; verifica((a < b) ? 32'd1 : 32'd0, "SLTU");
            op = 4'b0111; verifica(a << b[4:0], "SLL");
            op = 4'b1000; verifica(a >> b[4:0], "SRL");
            op = 4'b1001; verifica($signed(a) >>> b[4:0], "SRA");
        end

        $display("");
        $display("==============================================");
        $display("     TESTE ALEATORIO DA ULA (10.000 CASOS)");
        $display("==============================================");
        $display("TOTAL: %0d testes | PASSOU: %0d | FALHOU: %0d",
                 testes, testes - erros, erros);
        if (erros == 0)
            $display("RESULTADO: TODOS OS TESTES PASSARAM");
        else
            $display("RESULTADO: EXISTEM FALHAS");
        $display("==============================================");
        $finish;
    end

endmodule
