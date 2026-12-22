; RTC.COM - V20-MBC, MS-DOS 2.11
; nasm -f bin -o RTC.COM RTC.ASM
; One-way sync from the DS3231 (IOS 84h), no RTC writes.
cpu 8086
bits 16
org 100h
    push cs
    pop ds
    in al,2
    test al,2                ; ignore CP/M Autoexec and serial flags
    jnz read
    mov dx,absent
    mov al,1
    jmp report
read:
    pushf
    cli
    mov al,84h
    out 1,al
    mov bx,snapshot
    mov cx,7
.next:
    in al,0
    mov [bx],al
    inc bx
    loop .next
    popf
    cmp byte [snapshot],59
    ja invalid
    cmp byte [snapshot+1],59
    ja invalid
    cmp byte [snapshot+2],23
    ja invalid
    xor cx,cx
    mov cl,[snapshot+5]
    cmp cl,99
    ja invalid
    add cx,2000
    mov dx,[snapshot+3]     ; DH month, DL day
    xor bx,bx
    mov bl,dh
    dec bl
    cmp bl,11
    ja invalid
    mov al,[days+bx]
    cmp dh,2
    jne .check
    test cl,3               ; valid for years 2000..2099
    jnz .check
    inc al
.check:
    or dl,dl
    jz invalid
    cmp dl,al
    ja invalid
    mov ah,2bh
    int 21h
    or al,al
    jnz rejected
    mov cx,[snapshot+1]     ; CH hour, CL minute
    mov dh,[snapshot]
    xor dl,dl
    mov ah,2dh
    int 21h
    or al,al
    jnz rejected
    mov dx,ok
    xor al,al
    jmp short report
invalid:
    mov dx,bad
    mov al,2
    jmp short report
rejected:
    mov dx,doserr
    mov al,3
report:
    push ax
    mov ah,9
    int 21h
    pop ax
    mov ah,4ch
    int 21h
days db 31,28,31,30,31,30,31,31,30,31,30,31
ok db 'RTC: DOS date and time set.',13,10,'$'
absent db 'RTC: DS3231 not detected by IOS.',13,10,'$'
bad db 'RTC: Invalid date or time. Check IOS.',13,10,'$'
doserr db 'RTC: DOS rejected date or time.',13,10,'$'
snapshot times 7 db 0
