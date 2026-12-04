IVERILOG = iverilog -g2012 -Wall
VVP      = vvp
BUILD    = build
N       ?= 3

SRCS = src/top/*.v src/control/*.v src/datapath/*.v src/components/*.v src/memory/*.v

.PHONY: all test auto reset bordas alu recursivo prof hanoi sim clean

all: test

$(BUILD):
	mkdir -p $(BUILD)

test: auto reset bordas alu recursivo prof hanoi

auto: | $(BUILD)
	$(IVERILOG) -s testbench_automatizado -o $(BUILD)/teste_auto $(SRCS) testbench/testbench_automatizado.v
	$(VVP) $(BUILD)/teste_auto

reset: | $(BUILD)
	$(IVERILOG) -s testbench_reset -o $(BUILD)/teste_reset $(SRCS) testbench/testbench_reset.v
	$(VVP) $(BUILD)/teste_reset

bordas: | $(BUILD)
	$(IVERILOG) -s testbench_bordas -o $(BUILD)/teste_bordas $(SRCS) testbench/testbench_bordas.v
	$(VVP) $(BUILD)/teste_bordas

alu: | $(BUILD)
	$(IVERILOG) -s testbench_alu_random -o $(BUILD)/teste_alu_rand src/datapath/alu.v testbench/testbench_alu_random.v
	$(VVP) $(BUILD)/teste_alu_rand

recursivo: | $(BUILD)
	$(IVERILOG) -s testbench_recursivo -o $(BUILD)/teste_recursivo $(SRCS) testbench/testbench_recursivo.v
	$(VVP) $(BUILD)/teste_recursivo

hanoi: | $(BUILD)
	$(IVERILOG) -s testbench_hanoi -Ptestbench_hanoi.N_DISCOS=$(N) -o $(BUILD)/teste_hanoi $(SRCS) testbench/testbench_hanoi.v
	$(VVP) $(BUILD)/teste_hanoi

sim: | $(BUILD)
	$(IVERILOG) -s testbench_system -o $(BUILD)/torre_hanoi $(SRCS) testbench/testbench_system.v
	$(VVP) $(BUILD)/torre_hanoi

clean:
	rm -rf $(BUILD)/*
