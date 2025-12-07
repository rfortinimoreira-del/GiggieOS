[org 0x7c00]
bits 16

; GiggieOS bootloader (minimal MBR style)
; Assembled with: nasm -f bin bootloader.asm -o boot.bin

start:
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0x7c00
    sti

    ; save drive number (DL contains drive number from BIOS)
    mov [BOOT_DRIVE], dl

    ; Destination segment: 0x1000:0x0000 (physical 0x10000)
    mov ax, 0x1000
    mov es, ax
    xor bx, bx

    ; load sectors starting at LBA = 2 (sector 2) into 0x1000:0x0000
    mov si, 2          ; LBA starting sector
    mov cx, 20         ; number of sectors to read (adjust if kernel bigger)

read_loop:
    push cx

    ; Convert LBA (in SI) -> CH (cylinder), CL (sector), DH (head)
    mov ax, si         ; ax = LBA
    mov bx, 18         ; sectors per track
    xor dx, dx
    div bx             ; ax = q1 = LBA/18, dx = r1 = LBA%18
    mov cl, dl
    inc cl             ; sector numbers start at 1

    mov bx, 2
    xor dx, dx
    div bx             ; ax = cylinder, dx = head
    mov ch, al         ; cylinder
    mov dh, dl         ; head

    mov dl, [BOOT_DRIVE]

    mov ah, 0x02       ; BIOS read sector
    mov al, 1          ; read 1 sector
    int 0x13
    jc disk_error

    add bx, 512/1      ; advance ES:BX by 512 (BX only, ES fixed)
    inc si             ; next LBA

    pop cx
    dec cx
    jnz read_loop

    ; Jump to loaded kernel at 0x1000:0x0000
    jmp 0x1000:0x0000

disk_error:
    mov si, disk_err_msg
    call print_string
    hlt

; simple teletype print using BIOS int10
print_string:
    mov ah, 0x0e
.print_loop:
    lodsb
    cmp al, 0
    je .print_done
    int 0x10
    jmp .print_loop
.print_done:
    ret

disk_err_msg db "Disk read error",0

BOOT_DRIVE db 0

; Fill to 510 bytes then signature
times 510-($-$$) db 0
dw 0xAA55
