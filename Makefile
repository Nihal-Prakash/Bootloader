.PHONY: all run clean

all: boot.bin

boot.o: boot.s
	as --32 -g $< -o $@

boot.elf: boot.o
	ld -m elf_i386 -Ttext 0x7c00 -e _start $< -o $@

boot.bin: boot.elf
	objcopy -O binary -j .text $< $@
	test "$$(wc -c < $@)" -eq 512

disk.img: boot.bin bzImage
	cp boot.bin $@
	truncate -s 1024 $@
	cat bzImage >> $@
	truncate -s %512 $@
	
run: disk.img
	qemu-system-x86_64 -machine pc -drive file=disk.img,format=raw,if=ide -boot c

clean:
	rm -f boot.o boot.elf boot.bin disk.img
