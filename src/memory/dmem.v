module dmem(
    input clk,
    input we,
    input [2:0] funct3,
    input [31:0] a,
    input [31:0] wd,
    output reg [31:0] rd
);

    reg [31:0] RAM [0:2047];

    integer i;

    wire [31:0] word;
    reg [7:0] byte_val;
    reg [15:0] half_val;

    // Inicializa a memoria com zero
    initial begin
        for (i = 0; i < 2048; i = i + 1)
            RAM[i] = 32'b0;
    end

    // Escrita sincronizada com o clock (sb, sh, sw)
    always @(posedge clk) begin
        if (we) begin
            case(funct3)
                3'b000: begin // sb
                    case(a[1:0])
                        2'b00: RAM[a[12:2]][7:0]   <= wd[7:0];
                        2'b01: RAM[a[12:2]][15:8]  <= wd[7:0];
                        2'b10: RAM[a[12:2]][23:16] <= wd[7:0];
                        2'b11: RAM[a[12:2]][31:24] <= wd[7:0];
                    endcase
                end
                3'b001: begin // sh
                    if (a[1])
                        RAM[a[12:2]][31:16] <= wd[15:0];
                    else
                        RAM[a[12:2]][15:0]  <= wd[15:0];
                end
                default: // sw
                    RAM[a[12:2]] <= wd;
            endcase
        end
    end

    // Leitura combinacional (lb, lh, lw, lbu, lhu)
    assign word = RAM[a[12:2]];

    always @(*) begin
        case(a[1:0])
            2'b00: byte_val = word[7:0];
            2'b01: byte_val = word[15:8];
            2'b10: byte_val = word[23:16];
            2'b11: byte_val = word[31:24];
        endcase

        half_val = a[1] ? word[31:16] : word[15:0];

        case(funct3)
            3'b000:  rd = {{24{byte_val[7]}}, byte_val};   // lb
            3'b001:  rd = {{16{half_val[15]}}, half_val};  // lh
            3'b010:  rd = word;                            // lw
            3'b100:  rd = {24'b0, byte_val};               // lbu
            3'b101:  rd = {16'b0, half_val};               // lhu
            default: rd = word;
        endcase
    end

endmodule
