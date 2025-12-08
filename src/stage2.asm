; Stage2 loader - carrega kernel.bin para 0x1000:0x0000
[org 0x8000]
bits 16

start:
    cli
    mov si, msg_stage2
    call print_string

    ; Load kernel starting at LBA 10
    mov bx, 0          ; offset within ES (in bytes)
    mov ax, 0x1000
    mov es, ax
    mov cx, 20         ; number of sectors to read (adjustable)
    mov si, 10         ; starting LBA
.read_loop:
    ; Convert LBA (in SI) to CHS: use 18 sectors/track, 2 heads
    mov ax, si
    mov bx, 18
    xor dx, dx
    div bx             ; AX = q1, DX = r1
    mov cl, dl
    inc cl             ; sector = r1 + 1
    mov bx, 2
    xor dx, dx
    div bx             ; AX = cylinder, DX = head
    mov ch, al         ; cylinder
    mov dh, dl         ; head

    mov dl, [BOOT_DRIVE]
    mov al, 1
    mov ah, 0x02       ; BIOS read sector
    mov bx, 0          ; ES:BX destination low
    ; set ES:BX according to current bx offset
    ; compute destination offset in BX (we use `bx` register later to increment)
    ; BIOS will write to ES:BX (ES already set to 0x1000)
    ; load destination pointer into BX via temp
    mov si, bx         ; keep byte offset in SI temporarily (will be zero first)
    int 0x13
    jc disk_error

    ; advance destination offset by 512
    add bx, 512
    inc si
    dec cx
    jnz .read_loop

    mov si, msg_ok
    call print_string
    jmp 0x1000:0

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

msg_stage2 db 'Stage2: loading kernel...',0x0d,0x0a,0
msg_ok db 'Stage2: kernel loaded',0x0d,0x0a,0
msg_err db 'Stage2: disk error!',0x0d,0x0a,0
BOOT_DRIVE db 0
