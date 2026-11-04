simular:
	cd ../work && vcs -sverilog -debug_access+all -kdb -timescale=1ns/1ps -f ../scripts/filelist.f
	cp ../rtl/vexriscv/*.init ../work/ 2>/dev/null || true
	cd ../work && ./simv

verdi:
	cd ../work && verdi -ssf tb_sim.fsdb &

limpar:
	rm -rf ../work/*
