# Processador RISC-V RV32I de Ciclo Único em Verilog

Projeto desenvolvido como parte da disciplina **Arquitetura de Computadores** (UFS — DCOMP), ministrada pelo **Prof. Calebe Micael**.

O objetivo é implementar, em Verilog, um processador **RISC-V RV32I de ciclo único** capaz de executar programas, além de validar seu funcionamento por meio de uma suíte abrangente de testbenches. Como demonstração, o processador executa um programa recursivo que resolve o problema da Torre de Hanói.

---

## Torre de Hanói

Como demonstração prática, foi desenvolvido um programa em Assembly RISC-V que resolve recursivamente o problema da Torre de Hanói.

O problema consiste em transferir uma pilha de discos de uma haste de origem para uma haste de destino, utilizando uma haste auxiliar.

As regras são:

1. Apenas um disco pode ser movido por vez.
2. Um disco maior nunca pode ficar sobre um disco menor.
3. Somente o disco que estiver no topo de uma haste pode ser movimentado.

O algoritmo utiliza recursividade para resolver o problema:

1. Transferir os `n - 1` discos da origem para a haste auxiliar.
2. Mover o maior disco da origem para o destino.
3. Transferir os `n - 1` discos da haste auxiliar para o destino.

O número mínimo de movimentos é:

**M(n) = 2^n - 1**

O programa utiliza a pilha para preservar os registradores e os parâmetros das chamadas recursivas.

---

## Arquitetura e Instruções Suportadas

O processador implementa as **40 instruções da base RV32I**:

- **Tipo R:** `add`, `sub`, `sll`, `slt`, `sltu`, `xor`, `srl`, `sra`, `or`, `and`
- **Tipo I (ULA):** `addi`, `slti`, `sltiu`, `xori`, `ori`, `andi`, `slli`, `srli`, `srai`
- **Loads:** `lb`, `lh`, `lw`, `lbu`, `lhu` (com extensão de sinal/zero e suporte *little-endian*)
- **Stores:** `sb`, `sh`, `sw`
- **Desvios Condicionais (Tipo B):** `beq`, `bne`, `blt`, `bge`, `bltu`, `bgeu`
- **Saltos:** `jal`, `jalr` (com alinhamento do bit 0)
- **Tipo U:** `lui`, `auipc`
- **Sistema:** `ecall`, `ebreak`, `fence`

---

## Estrutura do Projeto

- `src/top/` — Módulos de topo (`riscvsingle.v`, `system.v`)
- `src/control/` — Unidade de controle (`controller.v`, `maindec.v`, `aludec.v`)
- `src/datapath/` — Caminho de dados (`datapath.v`, `alu.v`, `regfile.v`, `extend.v`)
- `src/components/` — Componentes básicos (`adder.v`, `flopr.v`, `mux2.v`, `mux3.v`)
- `src/memory/` — Memória de instruções (`imem.v`) e de dados (`dmem.v`)
- `program/` — Código Assembly (`hanoi.asm`), código de máquina (`programa.hex`) e programas `.hex` de referência (`exemplo.hex`, `ebreak.hex`, `autoteste.hex`, `fibonacci.hex`)
- `testbench/` — Suíte de testbenches unitários, de borda e de integração
- `build/` — Binários gerados durante a compilação
- `Makefile` — Automação de compilação e execução dos testes

---

## Requisitos

- **Icarus Verilog** (`iverilog` e `vvp`)
- **Make** (Linux/WSL/Git Bash) ou **PowerShell** (Windows)

---

## Como Executar

### 1. Usando o `Makefile` (Linux / WSL / Git Bash)

```bash
make          # Executa toda a suíte de testes automatizados
make auto     # Testes automatizados de instruções (36 testes)
make reset    # Testes de comportamento de reset (17 testes)
make bordas   # Testes de casos de borda e little-endian (17 testes)
make alu      # Fuzzing da ULA (10.000 vetores aleatórios)
make recursivo # Funções recursivas (soma, Fibonacci) + Bubble Sort
make prof     # Validação com arquivos .hex/.esperado
make hanoi N=15 # Torre de Hanói automatizada (ex.: 1, 2, 3, 5, 10 ou 15 discos)
make sim      # Execução interativa da Torre de Hanói (entrada via teclado)
make clean    # Remove os binários em build/
```

### 2. Usando PowerShell (Windows, sem `make`)

**Executar a suíte automatizada principal:**
```powershell
iverilog -g2012 -s testbench_automatizado -o build/teste_auto src/top/*.v src/control/*.v src/datapath/*.v src/components/*.v src/memory/*.v testbench/testbench_automatizado.v; vvp build/teste_auto
```

**Executar a Torre de Hanói interativa:**
```powershell
iverilog -g2012 -s testbench_system -o build/torre_hanoi src/top/*.v src/control/*.v src/datapath/*.v src/components/*.v src/memory/*.v testbench/testbench_system.v; vvp build/torre_hanoi
```

**Executar a Torre de Hanói automatizada (ex.: 15 discos):**
```powershell
iverilog -g2012 -s testbench_hanoi "-Ptestbench_hanoi.N_DISCOS=15" -o build/teste_hanoi src/top/*.v src/control/*.v src/datapath/*.v src/components/*.v src/memory/*.v testbench/testbench_hanoi.v; vvp build/teste_hanoi
```

---

## Descrição dos Testbenches

| Arquivo | Finalidade |
|---|---|
| `testbench_automatizado.v` | Valida as instruções da base RV32I (`R`, `I`, `U`, `B`, `J`, `lw`/`sw`, `lb`/`lh`/`lbu`/`lhu`, `sb`/`sh`, `fence` e `x0` imutável) — **36 testes**. |
| `testbench_reset.v` | Verifica o comportamento assíncrono do `reset`, bloqueio de `RegWrite`/`MemWrite` durante o reset e preservação de estado — **17 testes**. |
| `testbench_bordas.v` | Testa casos de borda e pegadinhas clássicas: overflow, wrap-around, `SLT` vs `SLTU`, `SRA` vs `SRL`, máscara de 5 bits no shift, acessos não-alinhados, *little-endian* (`0x11223344`), `JALR` com `rs1 == rd` e `EBREAK` — **17 testes**. |
| `testbench_alu_random.v` | Teste de *fuzzing* unitário da ULA com **1.000 vetores aleatórios por operação** (10.000 verificações no total) comparados a um modelo comportamental de referência. |
| `testbench_recursivo.v` | Executa funções recursivas (`soma(10)` e `fib(7)`) com uso intensivo de pilha, além do algoritmo **Bubble Sort** diretamente na memória de dados. |
| `testbench_hanoi.v` | Valida a execução completa do algoritmo recursivo **Torre de Hanói** (`program/programa.hex`), conferindo a quantidade e a sequência exata dos movimentos para `1`, `2`, `3`, `5`, `10` e `15` discos (até `32.767` movimentos). |
| `testbench_prof.v` | Valida a execução dos programas `.hex` de referência (`exemplo.hex`, `ebreak.hex`, `autoteste.hex` com as 40 instruções e `fibonacci.hex`), comparando registradores e PC final com os arquivos `.esperado` — **4 testes**. |
| `testbench_system.v` | Testbench interativo do sistema completo para executar a Torre de Hanói digitando o número de discos no terminal. |
| `testbench_ecall.v` | Testbench dedicado à verificação da detecção e atendimento das chamadas `ecall`. |
