.PHONY: all run clean

all: boot.bin

boot.o: boot.s
	as --32 -g $< -o $@

main.o: main.c
	gcc -m32 -Os -ffreestanding -fno-pie -fno-stack-protector -fno-asynchronous-unwind-tables -Wall -Wextra -c $< -o $@

boot.elf: boot.o main.o boot.ld
	ld -m elf_i386 -T boot.ld boot.o main.o -o $@

boot.bin: boot.elf
	objcopy -O binary -j .boot -j .stage2 $< $@
	truncate -s 1024 $@

disk.img: boot.bin bzImage
	cp boot.bin $@
	cat bzImage >> $@
	truncate -s %512 $@

run: disk.img
	qemu-system-x86_64 -machine pc -drive file=disk.img,format=raw,if=ide -boot c -monitor stdio -no-reboot -no-shutdown

clean:
	rm -f boot.o main.o boot.elf boot.bin disk.img
