# FLORA: superformula flowers (C64, Kick Assembler)
KICKASS ?= $(HOME)/KickAssembler/KickAss.jar
# personal settings (address of the Ultimate...): local.mk, not versioned
-include local.mk
ULTIMATE ?= c64-ultimate.local

build/flora.prg: $(wildcard src/*.asm)
	@mkdir -p build
	java -jar $(KICKASS) src/flora.asm -o $@ -odir ../build -vicesymbols | tail -25
	@test -f $@

vice: build/flora.prg
	x64sc -autostartprgmode 1 -autostart $<

# Send the program to the C64 Ultimate and run it
deploy: build/flora.prg
	curl -sS -m 15 -X POST --data-binary @$< http://$(ULTIMATE)/v1/runners:run_prg

d64: build/flora.prg
	c1541 -format "flora,fl" d64 build/flora.d64 -write $< flora

clean:
	rm -rf build
.PHONY: vice deploy d64 clean
