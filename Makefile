AS = as
LD = ld
LIBS = -l:libSDL2-2.0.so.0 -l:libpng16.so.16 -lc

emberhop: emberhop.o
	$(LD) -o $@ $< -dynamic-linker /lib64/ld-linux-x86-64.so.2 $(LIBS)

emberhop.o: src/*.s assets/*.png
	$(AS) --64 -g -o $@ src/main.s

.PHONY: run test clean
run: emberhop
	./emberhop

test: emberhop
	SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy ./emberhop --test

clean:
	rm -f emberhop emberhop.o
