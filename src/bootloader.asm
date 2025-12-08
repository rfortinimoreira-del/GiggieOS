; MBR Bootloader - mostra progresso e carrega stage2
[org 0x7c00]
bits 16

start:
    cli
    xor ax, ax
    mov ss, ax
    mov sp, 0x7c00
    sti

    ; save boot drive (DL contains BIOS drive number)
    mov [BOOT_DRIVE], dl

    mov si, msg_boot
    call print_string

    ; Progresso: barra visual
    mov si, bar_msg
    call print_string
    mov cx, 20
    mov di, bar_ptr
    mov al, '#'
.bar_loop:
    mov [di], al
    mov ah, 0x0e
    mov al, '#'
    int 0x10
    inc di
    loop .bar_loop
    mov si, bar_end
    call print_string

    mov si, msg_load
    call print_string

    ; Carrega stage2.bin (setores 1-9) para 0x8000
    mov cx, 9          ; number of sectors
    mov si, 1          ; starting LBA
    xor ax, ax
    mov es, ax         ; ES = 0x0000
    mov di, 0x8000     ; destination offset in ES
.next:
    ; compute LBA' = SI - 1
    mov ax, si
    dec ax             ; AX = LBA-1
    ; sector = (AX % 18) + 1
    mov bx, 18
    xor dx, dx
    div bx             ; AX = q1 = AX/18, DX = r = AX%18
    mov cl, dl
    inc cl             ; CL = sector
    ; compute head = q % 2, cylinder = q / 2
    ; AX currently holds q1
    mov bx, 2
    xor dx, dx
    div bx             ; AX = cylinder, DX = head
    mov ch, al         ; cylinder
    mov dh, dl         ; head
    ; prepare registers for int13
    mov dl, [BOOT_DRIVE]
    mov ah, 0x02
    mov al, 1
    ; set ES:BX to destination
    mov bx, di
    int 0x13
    jc disk_error
    ; show progress '.'
    mov si, dot_char
    call print_string
    ; advance destination
    add di, 512
    inc si
    loop .next

    mov si, msg_ok
    call print_string
    jmp 0x8000:0

disk_error:
    mov si, msg_err
    call print_string
    hlt

print_string:
    mov ah, 0x0e
.nextc:
    lodsb
    cmp al, 0
    je .done
    int 0x10
    jmp .nextc
.done:
    ret

msg_boot db 'Booting GiggieOS...',0x0d,0x0a,0
bar_msg db '[',0
bar_ptr times 20 db ' '
bar_end db ']',0x0d,0x0a,0
msg_load db 'Loading stage2...',0x0d,0x0a,0
msg_ok db 'Stage2 loaded!',0x0d,0x0a,0
msg_err db 'Disk error!',0x0d,0x0a,0
BOOT_DRIVE db 0
dot_char db '.',0

times 510-($-$$) db 0
dw 0xAA55
