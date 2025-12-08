; Stage2 loader - carrega kernel.bin para 0x1000:0x0000
[org 0x8000]
bits 16

start:
    cli

    mov si, msg_stage2
    call print_string

    ; set destination segment for kernel (0x1000:0000)
    mov ax, 0x1000
    mov es, ax

    mov bx, 0          ; destination offset within ES
    mov di, 10         ; starting LBA
    sect_count dw 20

read_sector_loop:
    ; compute CHS from LBA in DI
    mov ax, di
    xor dx, dx
    mov bp, 18
    div bp              ; AX = DI / 18 (quotient), DX = DI % 18 (remainder)
    mov si, ax          ; SI = quotient

    ; sector = remainder + 1
    mov cl, dl
    inc cl

    ; head = SI % 2
    mov ax, si
    and ax, 1
    mov dh, al          ; DH = head

    ; cylinder = SI / 2
    mov ax, si
    shr ax, 1
    mov ch, al          ; CH = cylinder low

    ; prepare int13 registers

    mov ah, 0x02        ; read sectors
    mov al, 1           ; read 1 sector at a time

    ; perform disk read to ES:BX
    int 0x13
    jc disk_error

    add bx, 512         ; advance destination offset
    inc di              ; next LBA

    dec word [sect_count]
    jnz read_sector_loop

    mov si, msg_ok
    call print_string

    ; jump to kernel at 0x1000:0x0000
    jmp 0x1000:0x0000

disk_error:
    mov si, msg_err
    call print_string
    hlt
    jmp $

; simple print routine using BIOS teletype (int 0x10, AH=0x0E)
print_string:
    pusha
.print_loop:
    lodsb
    cmp al, 0
    je .print_done
    mov ah, 0x0E
    mov bh, 0
    mov bl, 0x07
    int 0x10
    jmp .print_loop
.print_done:
    popa
    ret

msg_stage2 db 'Stage2: loading kernel...',0x0d,0x0a,0
msg_ok db 'Stage2: kernel loaded',0x0d,0x0a,0
msg_err db 'Stage2: disk error!',0x0d,0x0a,0
