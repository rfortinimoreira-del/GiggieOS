; Kernel base para KiddieOS-like

[org 0x1000]
bits 16

start:
    cli
    mov ax, 0x1000
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0xFF00

    call init_serial
    call init_vga
    call init_keyboard
    sti

    call shell_main
    hlt

; -----------------------------------------------------------------
; VGA / serial / keyboard driver (INT9) / small shell
; -----------------------------------------------------------------

init_serial:
    ; basic serial init on COM1 (0x3F8)
    mov dx, 0x3FB
    mov al, 0x80
    out dx, al        ; enable DLAB
    mov dx, 0x3F8
    mov al, 0x01
    out dx, al        ; divisor low
    mov dx, 0x3F9
    mov al, 0x00
    out dx, al        ; divisor high
    mov dx, 0x3FB
    mov al, 0x03
    out dx, al        ; 8N1
    ret

init_vga:
    ; set 80x25 text mode
    mov ah, 0x00
    mov al, 0x03
    int 0x10
    ; clear screen
    mov ah, 0x06
    mov al, 0
    mov bh, 0x07
    mov cx, 0
    mov dx, 0x184f
    int 0x10
    ret

; keyboard driver: install INT 9 handler
init_keyboard:
    cli
    ; set DS=0 to write IVT
    push ax
    push ds
    xor ax, ax
    mov ds, ax
    ; store offset and segment for vector 9 (9*4 = 0x24)
    mov word [0x24], keyboard_isr
    mov word [0x26], 0x1000
    pop ds
    pop ax
    ; enable IRQ1 on PIC (assume unmasked)
    sti
    ret

; keyboard buffer
kbd_buf_head dw 0
kbd_buf_tail dw 0
kbd_buffer times 256 db 0

; translate scancode (set 1) to ASCII for common keys
; index by scancode, 0=unused
scancode_map:
    times 256 db 0
    ; we'll patch some common keys after the table using equates

; ISR for keyboard (INT 9)
keyboard_isr:
    pusha
    ; read scancode
    in al, 0x60
    ; check key release (high bit set)
    test al, 0x80
    jnz .is_release
    ; map scancode to ascii (simple)
    mov bl, al
    xor bx, bx
    mov bl, al
    mov di, scancode_map
    add di, bx
    mov al, [di]
    cmp al, 0
    je .is_done
    ; store in kbd buffer
    cli
    mov ax, [kbd_buf_head]
    mov si, ax
    mov [kbd_buffer + si], al
    inc si
    and si, 0xFF
    mov [kbd_buf_head], si
    sti
.is_done:
    ; send EOI to PIC
    mov al, 0x20
    out 0x20, al
    popa
    iret
.is_release:
    ; ignore releases
    mov al, 0x20
    out 0x20, al
    popa
    iret

; helper to get a character from buffer (returns AL=0 if none)
kbd_get_char:
    cli
    mov ax, [kbd_buf_tail]
    mov si, ax
    mov al, [kbd_buffer + si]
    cmp al, 0
    je .nochar
    ; clear slot
    mov byte [kbd_buffer + si], 0
    inc si
    and si, 0xFF
    mov [kbd_buf_tail], si
    sti
    ret
.nochar:
    sti
    xor al, al
    ret

; ----------------- Shell and helpers -----------------
shell_welcome db 'GiggieOS shell v0.1',0x0d,0x0a,0
prompt db 'GiggieOS> ',0
unknown_cmd db 'Unknown command. Type help',0x0d,0x0a,0
help_msg db 'Commands: help, clear, reboot, echo <text>',0x0d,0x0a,0

cmd_buffer times 128 db 0

shell_main:
    push bp
    mov bp, sp
    mov si, shell_welcome
    call print_string
.loop:
    mov si, prompt
    call print_string
    lea di, [cmd_buffer]
    call shell_readline
    lea si, [cmd_buffer]
    call shell_handle
    jmp .loop
    pop bp
    ret

print_string:
    mov ah, 0x0e
.ps_loop:
    lodsb
    cmp al, 0
    je .ps_done
    int 0x10
    ; mirror to serial
    push dx
    mov dx, 0x3F8
    out dx, al
    pop dx
    jmp .ps_loop
.ps_done:
    ret

; shell_readline: reads chars into DI buffer, zero-terminate
shell_readline:
    xor cx, cx
    ; read from kbd buffer (filled by ISR) until CR
.sr_wait:
    call kbd_get_char
    cmp al, 0
    je .sr_wait
    cmp al, 0x0d
    je .sr_done
    cmp al, 0x08
    je .sr_back
    mov [di], al
    inc di
    mov ah, 0x0e
    int 0x10
    inc cx
    jmp .sr_wait
.sr_back:
    cmp cx, 0
    je .sr_wait
    dec di
    dec cx
    ; backspace visual
    mov ah, 0x0e
    mov al, 0x08
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 0x08
    int 0x10
    jmp .sr_wait
.sr_done:
    mov byte [di], 0
    ret

; simple handler for commands
shell_handle:
    ; compare with 'help'
    push si
    mov bx, help_str
    call str_eq
    pop si
    cmp al, 1
    je .do_help
    ; clear
    push si
    mov bx, clear_str
    call str_eq
    pop si
    cmp al, 1
    je .do_clear
    ; reboot
    push si
    mov bx, reboot_str
    call str_eq
    pop si
    cmp al, 1
    je .do_reboot
    ; echo (starts with)
    push si
    mov bx, echo_str
    call starts_with
    pop si
    cmp al, 1
    je .do_echo

    mov si, unknown_cmd
    call print_string
    ret
.do_help:
    mov si, help_msg
    call print_string
    ret
.do_clear:
    call init_vga
    ret
.do_reboot:
    int 0x19
    ret
.do_echo:
    ; skip 'echo '
    add si, 5
    call print_string
    ret

; small string utilities
help_str db 'help',0
clear_str db 'clear',0
reboot_str db 'reboot',0
echo_str db 'echo ',0

str_eq:
    ; returns AL=1 if equal, 0 otherwise
    push si
    push di
    mov di, si
.se_loop:
    mov al, [si]
    mov dl, [bx]
    cmp al, dl
    jne .se_false
    cmp al, 0
    je .se_true
    inc si
    inc bx
    jmp .se_loop
.se_false:
    mov al, 0
    jmp .se_end
.se_true:
    mov al, 1
.se_end:
    pop di
    pop si
    ret

starts_with:
    push si
    push di
    push bx
    mov di, si
.sw_loop:
    mov al, [si]
    mov bl, [bx]
    cmp bl, 0
    je .sw_true
    cmp al, bl
    jne .sw_false
    inc si
    inc bx
    jmp .sw_loop
.sw_true:
    mov al, 1
    jmp .sw_end
.sw_false:
    mov al, 0
.sw_end:
    pop bx
    pop di
    pop si
    ret

; initialize a minimal scancode map for common keys
; we'll patch entries manually
; e.g., scancode 0x02 -> '1', 0x03 -> '2', 0x10 -> 'q', 0x11 -> 'w', etc.
; For brevity fill only letters, digits and a few symbols
scancode_map_table:
    times 256 db 0
    ; patch digits
    ; scancode set 1: 0x02..0x0B => '1'..'0'
    db 0,0, '1','2','3','4','5','6','7','8','9','0'

; EOF

