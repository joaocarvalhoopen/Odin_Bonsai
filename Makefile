all:
	odin build . -out:odin_bonsai.exe -o:speed

clean:
	rm -f odin_bonsai.exe

run:
	./odin_bonsai.exe
