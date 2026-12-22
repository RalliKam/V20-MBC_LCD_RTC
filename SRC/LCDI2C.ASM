; V20-MBC A250220, DOS 2.11, stock IOS, fitted U10 on mainboard.
; nasm -f bin LCDI2C.ASM -o LCDI2C.COM
; J7.18 GPA0 = SDA, J7.16 GPA1 = SCL. Reserve port A.
; Open drain via IODIRA. Latches stay low. Use a short dedicated cable.
; PCF8574 backpack P0 RS, P1 RW, P2 E, P3 BL, P4..7 D4..7.
; LCDI2C 512 or LCDI2C 1024. RAM is specified, not measured.
cpu 8086
bits 16
org 100h
start:
    push cs
    pop ds
    cld
    mov si,81h
    call token
    cmp al,'5'
    jne .big
    cmp word [si],'12'
    jne usage
    add si,2
    jmp short .end
.big:
    cmp al,'1'
    jne usage
    cmp word [si],'02'
    jne usage
    cmp byte [si+2],'4'
    jne usage
    add si,3
    mov word [ram],'10'
    mov word [ram+2],'24'
.end:
    call token
    cmp al,13
    jne usage
    ; MS-DOS version: AL major, AH minor in binary.
    mov ah,30h
    int 21h
    add al,'0'
    mov [major],al
    mov al,ah
    aam
    add ax,3030h
    xchg ah,al
    mov [minor],ax
    ; Respect the printer mode and never disable it.
    mov al,83h
    call readios
    test al,1
    jnz printer
    jmp short configure
token:
    lodsb
    cmp al,' '
    je token
    cmp al,9
    je token
    ret
usage:
    mov dx,help
    mov al,1
    jmp short fail
printer:
    mov dx,spp
    mov al,2
    jmp short fail
missing:
    mov dx,err
    mov al,3
fail:
    push ax
    mov ah,9
    int 21h
    pop ax
    mov ah,4ch
    int 21h
configure:
    mov al,0ffh
    call lines
    mov ax,0003h             ; GPIOA output latch = 0 for both lines
    call writeios
    mov ax,0307h             ; enable weak internal pull-ups on SDA/SCL
    call writeios
    mov al,81h
    call readios
    and al,3
    cmp al,3
    jne missing
    ; One dedicated PCF8574 or PCF8574A on this bit-banged bus.
    ; Probe only the two usual addresses. No requests on J3.
    mov al,4eh               ; 27h write
    call begin
    jnc selected
    call stop
    mov al,7eh               ; 3Fh write
    call begin
    jnc selected
noack:
    call stop
    mov dx,nack
    mov al,4
    jmp fail
selected:
    mov al,08h
    call gpio
    ; HD44780 reset sequence, slow delays for 4/8 MHz.
    xor dl,dl
    call delay
    call delay
    call delay
    mov al,30h
    call nibble
    call delay
    mov al,30h
    call nibble
    call delay
    mov al,30h
    call nibble
    call delay
    mov al,20h
    call nibble
    call delay
    mov al,28h               ; 4-bit, two lines, 5x8
    call send
    mov al,08h
    call send
    mov al,01h
    call send
    call delay
    mov al,06h
    call send
    mov al,0ch
    call send
    mov si,line1
    mov al,80h
    call row
    mov al,0c0h
    call row
    mov al,08h
    call gpio
    call stop
    mov ax,4c00h
    int 21h
row:
    xor dl,dl
    call send
    inc dl
    mov cx,16
.next:
    lodsb
    call send
    loop .next
    ret
send:
    push ax
    call nibble
    pop ax
    shl al,1
    shl al,1
    shl al,1
    shl al,1
nibble:
    and al,0f0h
    or al,08h
    or al,dl
    call gpio
    or al,04h
    call gpio
    and al,0fbh
gpio:
    call putbyte
    jc noack
    ret

; Release a line with a 1 in IODIRA, pull low with a 0.
; GPA1 = SCL, GPA0 = SDA. Other port A pins remain inputs.
lines:
    push ax
    mov ah,al
    mov al,05h
    call writeios
    pop ax
    ret
stop:
    mov al,0fch
    call lines
    mov al,0feh
    call lines
    mov al,0ffh
    jmp lines
begin:
    push ax
    mov al,0feh
    call lines
    mov al,0fch
    call lines
    pop ax
putbyte:
    push ax
    push bx
    mov bh,al
    mov bl,8
.bit:
    mov al,0fch
    shl bh,1
    adc al,0
    call lines
    or al,2
    call lines
    and al,0fdh
    call lines
    dec bl
    jnz .bit
    mov al,0fdh
    call lines
    mov al,0ffh
    call lines
    mov al,81h
    call readios
    mov bh,al
    mov al,0fdh
    call lines
    and bh,3
    cmp bh,2                ; SCL high, SDA low
    je .ok
    stc
    jmp short .done
.ok:
    clc
.done:
    pop bx
    pop ax
    ret
writeios:
    pushf
    cli
    out 1,al
    mov al,ah
    out 0,al
    popf
    ret
readios:
    pushf
    cli
    out 1,al
    in al,0
    popf
    ret
delay:
    xor cx,cx
.wait:
    loop .wait
    ret
line1 db 'V20-MBC  '
ram   db ' 512 KB'
line2 db 'MS-DOS '
major db '0.'
minor db '00     '
help db 'Use LCDI2C 512 or LCDI2C 1024 (installed KB).',13,10,'$'
spp  db 'SPP active. Release printer port first.',13,10,'$'
err  db 'Check U10 and J7. SDA and SCL must both be high at idle.',13,10,'$'
nack db 'LCD I2C error. Check J7 wiring, 27h/3Fh and power.',13,10,'$'
