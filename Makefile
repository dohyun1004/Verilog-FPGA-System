# Run from the repository root. Requires licensed VCS / Verdi.
VCS ?= vcs
VERDI ?= verdi
CYCLES ?= 500
VCS_FLAGS = -full64 -sverilog -timescale=1ns/1ps -debug_access+all -kdb -lca
DEFINES = +define+VCS+SIM_ROM+SIGNAL_DEBUG

.PHONY: comp sim verdi clean
comp:
	$(VCS) $(VCS_FLAGS) $(DEFINES) -f sim/files.f -top tb_rv32i -o sim/simv -l sim/comp.log

sim:
	./sim/simv +CYCLES=$(CYCLES) -l sim/sim.log

verdi:
	$(VERDI) -sv $(DEFINES) -f sim/files.f -top tb_rv32i

clean:
	rm -rf sim/simv sim/simv.daidir sim/csrc sim/comp.log sim/sim.log sim/rv32i.vcd
