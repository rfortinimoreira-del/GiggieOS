; GiggieOS kernel (16-bit real mode)
; Loaded by our bootloader at 0x1000:0x0000
; Assemble with: nasm -f bin kernel.asm -o kernel.bin

bits 16
org 0x0000

start:
    cli
    mov ax, 0x1000
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0xFF00
    sti

    call clear_screen
    mov si, welcome_msg
    call print_string

shell_loop:
    mov si, prompt
    call print_string
    mov di, cmd_buffer
    call read_line
    ; DI points to buffer end (zero-terminated at buffer start)
    mov si, cmd_buffer
    call handle_command
    jmp shell_loop

; ----------------------
; Command handler
; ----------------------
handle_command:
    ; test empty
    mov al, [si]
    cmp al, 0
    je .done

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

    ; ls
    push si
    mov bx, ls_str
    call str_eq
    pop si
    cmp al, 1
    je .do_ls

    ; reboot
    push si
    mov bx, reboot_str
    call str_eq
    pop si
    cmp al, 1
    je .do_reboot

    ; hello
    push si
    mov bx, hello_str
    call str_eq
    pop si
    cmp al, 1
    je .do_hello

    ; about
    push si
    mov bx, about_str
    call str_eq
    pop si
    cmp al, 1
    je .do_about

    ; font (show custom font in graphics mode)
    push si
    mov bx, font_str
    call str_eq
    pop si
    cmp al, 1
    je .do_font

    ; echo - starts with "echo"
    push si
    mov bx, echo_str
    call starts_with
    pop si
    cmp al, 1
    je .do_echo

    ; cat - starts with "cat "
    push si
    mov bx, cat_str
    call starts_with
    pop si
    cmp al, 1
    je .do_cat

    ; unknown
    mov si, unknown_cmd
    call print_string
    jmp .done

.do_help:
    mov si, help_msg
    call print_string
    jmp .done

.do_clear:
    call clear_screen
    jmp .done

.do_ls:
    mov si, ls_msg
    call print_string
    jmp .done

.do_reboot:
    ; BIOS bootstrap interrupt
    int 0x19
    jmp .done

.do_hello:
    mov si, hello_msg
    call print_string
    jmp .done

.do_about:
    mov si, about_msg
    call print_string
    jmp .done

.do_font:
    call display_font
    jmp .done

.do_echo:
    ; print substring after 'echo ' (5 bytes)
    add si, 5
    call print_string
    jmp .done

.do_cat:
    ; advance past 'cat '
    add si, 4
    ; compare with 'readme' or 'license'
    push si
    mov bx, readme_name
    call str_eq
    pop si
    cmp al,1
    je .cat_readme

    push si
    mov bx, license_name
    call str_eq
    pop si
    cmp al,1
    je .cat_license

    mov si, cat_nf
    call print_string
    jmp .done

.cat_readme:
    mov si, readme_content
    call print_string
    jmp .done

.cat_license:
    mov si, license_content
    call print_string
    jmp .done

.done:
    ret

; ----------------------
; Helpers
; ----------------------
; print_string: DS:SI -> zero terminated string
print_string:
    mov ah, 0x0e
.ps_loop:
    lodsb
    cmp al, 0
    je .ps_done
    int 0x10
    jmp .ps_loop
.ps_done:
    ret

; clear_screen (simple): use BIOS to scroll full screen
clear_screen:
    mov ah, 0x06
    mov al, 0
    mov bh, 0x07
    mov cx, 0
    mov dx, 0x184f
    int 0x10
    ret

; read_line: reads chars into DI, zero-terminate
; uses BIOS int16
read_line:
    xor si, si
    mov cx, 0
.rl_loop:
    mov ah, 0x00
    int 0x16
    cmp al, 0x0d
    je .rl_done
    cmp al, 0x08
    je .rl_backspace
    ; echo
    mov ah, 0x0e
    int 0x10
    mov [di], al
    inc di
    inc cx
    jmp .rl_loop
.rl_backspace:
    cmp cx, 0
    je .rl_loop
    dec di
    dec cx
    ; move cursor back, print space, move back again
    mov ah, 0x0e
    mov al, 0x08
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 0x08
    int 0x10
    jmp .rl_loop
.rl_done:
    mov byte [di], 0
    ret

; str_eq: compare DS:SI (string input) with DS:BX (other string)
; returns AL = 1 if equal, 0 otherwise
str_eq:
    push si
    push di
    mov di, si
    ; SI holds input, BX holds comparing string
    mov cx, 0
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

; starts_with: checks if DS:SI starts with DS:BX
; returns AL = 1 if true
starts_with:
    push si
    push di
    push bx
    mov di, si
    mov dx, bx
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

; ----------------------
; Graphics font renderer (procedural font)
; ----------------------
; set_graphics_mode: switch to 320x200 256-color (mode 0x13)
set_graphics_mode:
    mov ah, 0x00
    mov al, 0x13
    int 0x10
    ret

; set_text_mode: return to 80x25 text mode (0x03)
set_text_mode:
    mov ah, 0x00
    mov al, 0x03
    int 0x10
    ret

; draw_pixel: put pixel at (cx,dx) with color in al
; inputs: CX = x, DX = y, AL = color
draw_pixel:
    push ax
    push bx
    push si
    push di
    ; compute offset = y*320 + x  (y in DX, x in CX)
    mov ax, dx
    mov bx, 320
    mul bx          ; DX:AX = AX * BX -> AX = low word of y*320
    add ax, cx      ; AX = offset
    ; set segment to VGA memory and write
    mov bx, ax      ; save offset in BX
    mov ax, 0xA000
    mov es, ax
    mov di, bx
    ; AL already has color
    mov es:[di], al
    pop di
    pop si
    pop bx
    pop ax
    ret

; draw_glyph: procedural 8x8 glyph generator for ASCII in AL
; inputs: AL = character code, CX = x, DX = y
draw_glyph:
    push ax
    push bx
    push cx
    push dx
    mov bl, al      ; bl = char code
    mov si, 0       ; row index
.dg_row:
    ; generate a pseudo-random 8-bit pattern from char and row
    mov al, bl
    mov cx, si
    xor al, cl
    ; rotate left by si
    ; CL already holds row index (low byte of CX)
    rol al, cl
    mov bh, al      ; pattern
    ; draw 8 pixels
    mov di, 0
.dg_col:
    mov al, bh
    and al, 0x80
    jz .dg_skip
    ; set pixel at (CX+di, DX+SI)
    push cx
    push dx
    add cx, di
    add dx, si
    mov al, 0x0F    ; white color
    call draw_pixel
    pop dx
    pop cx
.dg_skip:
    shl bh, 1
    inc di
    cmp di, 8
    jl .dg_col
    inc si
    cmp si, 8
    jl .dg_row
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; display_font: switch to graphics, draw glyphs 32..126, wait key, back to text
display_font:
    call set_graphics_mode
    ; clear screen (fill with black)
    mov ax, 0xA000
    mov es, ax
    xor di, di
    mov cx, 320*200/2
    mov ax, 0
    rep stosw

    ; draw characters in an 16x6 grid (16 columns)
    mov si, 32
    mov bp, 0 ; row
.df_loop:
    mov bx, 0 ; col
.df_col:
    ; compute x = col*18, y = row*18
    mov cx, bx
    imul cx, 18
    mov dx, bp
    imul dx, 18
    mov al, [si]
    call draw_glyph
    inc si
    inc bx
    cmp si, 127
    jge .df_done
    cmp bx, 16
    jl .df_col
    inc bp
    jmp .df_loop
.df_done:
    ; wait for key
    mov ah, 0x00
    int 0x16
    call set_text_mode
    ret

; ----------------------
; Data and strings
; ----------------------
welcome_msg db "Welcome to GiggieOS v0.1",0x0d,0x0a,0
prompt db "GiggieOS> ",0
unknown_cmd db "Unknown command. Type 'help' for commands.",0x0d,0x0a,0

help_str db "help",0
clear_str db "clear",0
ls_str db "ls",0
reboot_str db "reboot",0
hello_str db "hello",0
about_str db "about",0
echo_str db "echo",0
cat_str db "cat ",0
font_str db "font",0

help_msg db "Available commands:",0x0d,0x0a, "  help, ls, cat <file>, echo <text>",0x0d,0x0a, "  clear, reboot, hello, about, font",0x0d,0x0a,0

ls_msg db "readme",0x0d,0x0a,"license",0x0d,0x0a,0

readme_name db "readme",0
license_name db "license",0

readme_content db "GiggieOS - small educational OS\r\nThis is a tiny demo kernel.",0x0d,0x0a,0
license_content db "MIT-like demo license. Not for production.",0x0d,0x0a,0

cat_nf db "File not found.",0x0d,0x0a,0

hello_msg db "Hello from GiggieOS!",0x0d,0x0a,0
about_msg db "GiggieOS v0.1 - minimal 16-bit kernel (assembly)",0x0d,0x0a,0

cmd_buffer times 256 db 0
