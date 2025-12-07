#!/bin/bash
set -euo pipefail

nasm -f bin bootloader.asm -o boot.bin
nasm -f bin kernel.asm -o kernel.bin

dd if=/dev/zero of=image.img bs=512 count=2880
dd if=boot.bin of=image.img conv=notrunc
dd if=kernel.bin of=image.img bs=512 seek=1 conv=notrunc

echo "Built image.img (floppy)"
