ASM=nasm
LD=ld

all: image.img

boot.bin: src/bootloader.asm
	$(ASM) -f bin src/bootloader.asm -o boot.bin

stage2.bin: src/stage2.asm
	$(ASM) -f bin src/stage2.asm -o stage2.bin

kernel.bin: src/kernel.asm
	$(ASM) -f bin src/kernel.asm -o kernel.bin

image.img: boot.bin stage2.bin kernel.bin
	dd if=/dev/zero of=image.img bs=512 count=2880
	dd if=boot.bin of=image.img conv=notrunc
	dd if=stage2.bin of=image.img bs=512 seek=1 conv=notrunc
	dd if=kernel.bin of=image.img bs=512 seek=10 conv=notrunc

run: image.img
	qemu-system-i386 -fda image.img -boot a -m 16M -nographic

clean:
	rm -f *.bin image.img
