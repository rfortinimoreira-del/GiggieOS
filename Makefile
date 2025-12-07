ASM=nasm

all: image.img

boot.bin: bootloader.asm
	$(ASM) -f bin bootloader.asm -o boot.bin

kernel.bin: kernel.asm
	$(ASM) -f bin kernel.asm -o kernel.bin

image.img: boot.bin kernel.bin
	dd if=/dev/zero of=image.img bs=512 count=2880
	dd if=boot.bin of=image.img conv=notrunc
	dd if=kernel.bin of=image.img bs=512 seek=1 conv=notrunc

run: image.img
	qemu-system-i386 -fda image.img -boot a -m 16M

clean:
	rm -f *.bin image.img
