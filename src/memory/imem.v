module imem(
    input  [31:0] a,
    output [31:0] rd
);

    reg [31:0] ROM [0:2047];

    integer i;

    // Carrega as instrucoes do arquivo hexadecimal
    initial begin
        for (i = 0; i < 2048; i = i + 1)
            ROM[i] = 32'h00000013; // NOP (addi x0, x0, 0)
        $readmemh("program/programa.hex", ROM, 0, 70);
    end

    // Cada instrucao ocupa 4 bytes
    assign rd = ROM[a[12:2]];

endmodule