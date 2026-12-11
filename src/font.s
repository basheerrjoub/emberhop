# 5x7 glyphs, five low bits per scanline, indexed from ASCII 47.
.section .rodata
glyphs:
.byte 1,1,2,4,8,16,16
.byte 14,17,19,21,25,17,14
.byte 4,12,4,4,4,4,14
.byte 14,17,1,2,4,8,31
.byte 30,1,1,14,1,1,30
.byte 2,6,10,18,31,2,2
.byte 31,16,16,30,1,1,30
.byte 6,8,16,30,17,17,14
.byte 31,1,2,4,8,8,8
.byte 14,17,17,14,17,17,14
.byte 14,17,17,15,1,2,12
.zero 49
.byte 14,17,17,31,17,17,17
.byte 30,17,17,30,17,17,30
.byte 15,16,16,16,16,16,15
.byte 30,17,17,17,17,17,30
.byte 31,16,16,30,16,16,31
.byte 31,16,16,30,16,16,16
.byte 15,16,16,23,17,17,15
.byte 17,17,17,31,17,17,17
.byte 14,4,4,4,4,4,14
.byte 7,2,2,2,2,18,12
.byte 17,18,20,24,20,18,17
.byte 16,16,16,16,16,16,31
.byte 17,27,21,21,17,17,17
.byte 17,25,25,21,19,19,17
.byte 14,17,17,17,17,17,14
.byte 30,17,17,30,16,16,16
.byte 14,17,17,17,21,18,13
.byte 30,17,17,30,20,18,17
.byte 15,16,16,14,1,1,30
.byte 31,4,4,4,4,4,4
.byte 17,17,17,17,17,17,14
.byte 17,17,17,17,17,10,4
.byte 17,17,17,21,21,27,17
.byte 17,17,10,4,10,17,17
.byte 17,17,10,4,4,4,4
.byte 31,1,2,4,8,16,31
gameName: .asciz "EMBERHOP"
begin: .asciz "ENTER TO PLAY"
keys: .asciz "A D  MOVE    SPACE  DOUBLE JUMP    P  PAUSE    M  SOUND"
flagText: .asciz "CHECKPOINT"
paused: .asciz "PAUSED"
goOn: .asciz "ENTER  RESUME    R  RETRY    ESC  TITLE"
complete: .asciz "ISLAND CLEAR"
victory: .asciz "DELIVERY MADE"
again: .asciz "ENTER TO PLAY AGAIN"
next: .asciz "ENTER FOR NEXT ISLAND"
countFormat: .asciz "%02d/%02d"
scoreFormat: .asciz "%d STARS COLLECTED"
stageFormat: .asciz "%d/3   %s"
.bss
stroke: .long 0
buf: .skip 64
.align 16
glyphRects: .skip 64*35*16
.text

# Centered label (string, center x, top, scale, rgba). Batch all glyphs.
label:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi
    mov r13d,esi
    mov r14d,edx
    mov r15d,ecx
    mov edi,r8d
    call color
    mov rdi,r12
    call strlen
    imul eax,6
    dec eax
    imul eax,r15d
    sar eax,1
    sub r13d,eax
    mov ebx,offset glyphRects
letter:
    movzx eax,byte ptr [r12]
    inc r12
    test eax,eax
    jz flush
    sub eax,47
    cmp eax,43
    ja space
    imul eax,7
    lea rdi,[glyphs+rax]
    mov esi,r14d
    mov ecx,7
row:
    movzx eax,byte ptr [rdi]
    mov edx,r13d
    mov r8d,5
bit:
    test eax,16
    jz 1f
    mov r9d,stroke
    mov r10d,edx
    sub r10d,r9d
    mov [rbx],r10d
    mov r10d,esi
    sub r10d,r9d
    mov [rbx+4],r10d
    lea r10d,[r15+r9*2]
    mov [rbx+8],r10d
    mov [rbx+12],r10d
    add rbx,16
1:  shl eax,1
    add edx,r15d
    dec r8d
    jnz bit
    add esi,r15d
    inc rdi
    dec ecx
    jnz row
space:
    imul eax,r15d,6
    add r13d,eax
    jmp letter
flush:
    mov rdi,renderer
    mov esi,offset glyphRects
    mov edx,ebx
    sub edx,esi
    shr edx,4
    call SDL_RenderFillRects
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
.macro say msg,x,y,s,c
    mov edi,offset \msg
    mov esi,\x
    mov edx,\y
    mov ecx,\s
    mov r8d,\c
    call label
.endm
.equ INK,0x1e183aff
.equ CREAM,0xfff8dcff
.equ GOLD,0xffcd45ff
.equ MINT,0x68ffe3ff
.equ GLASS,0x161733eb
ui:
    push rbx
    cmp dword ptr mode,TITLE
    jne hud
    box 0,0,W,H,0x13255b22
    mov dword ptr stroke,8
    say gameName,480,107,16,INK
    say gameName,480,96,16,INK
    mov dword ptr stroke,1
    say gameName,480,101,16,0xd54226ff
    say gameName,480,96,16,GOLD
    mov dword ptr stroke,0
    say gameName,480,93,16,CREAM
    box 328,274,304,63,INK
    box 333,279,294,48,GOLD
    test dword ptr ticks,32
    jz 1f
    box 333,279,294,48,MINT
1:  say begin,480,292,3,INK
    box 130,480,700,40,GLASS
    say keys,480,493,2,CREAM
    jmp uiDone
hud:
    box 20,18,260,54,GLASS
    box 20,70,260,3,0x53eddcff
    xor ebx,ebx
1:  mov edi,7
    imul esi,ebx,34
    add esi,33
    mov edx,31
    mov ecx,30
    mov r8d,28
    xor r9d,r9d
    call sprite
    inc ebx
    cmp ebx,health
    jl 1b
    mov edi,6
    mov esi,143
    mov edx,28
    mov ecx,34
    mov r8d,34
    xor r9d,r9d
    call sprite
    mov edi,offset buf
    mov esi,offset countFormat
    mov edx,stars
    mov ecx,total
    xor eax,eax
    call sprintf
    say buf,225,35,3,CREAM
    box 648,18,292,42,GLASS
    mov edi,offset buf
    mov esi,offset stageFormat
    mov edx,level
    mov rcx,[names+rdx*8]
    inc edx
    xor eax,eax
    call sprintf
    say buf,794,32,2,CREAM
    imul eax,dword ptr playerX,292
    xor edx,edx
    mov ecx,limit
    add ecx,W/2-140
    div ecx
    mov ecx,292
    cmp eax,ecx
    cmova eax,ecx
    mov ebx,eax
    box 648,57,ebx,3,GOLD
    cmp dword ptr mode,PLAY
    jne overlay
    cmp dword ptr notice,0
    je uiDone
    box 358,92,244,48,GLASS
    say flagText,480,105,3,MINT
    jmp uiDone
overlay:
    box 0,0,W,H,0x10103766
    box 172,146,616,241,0x161630f5
    box 172,146,616,5,MINT
    cmp dword ptr mode,PAUSED
    jne results
    say paused,480,198,9,CREAM
    say goOn,480,313,2,MINT
    jmp uiDone
results:
    cmp dword ptr mode,WON
    je 1f
    say complete,480,185,7,CREAM
    say next,480,331,3,MINT
    jmp 2f
1:  say victory,480,185,7,CREAM
    say again,480,331,3,MINT
2:  mov edi,offset buf
    mov esi,offset scoreFormat
    mov edx,bank
    xor eax,eax
    call sprintf
    say buf,480,267,3,GOLD
uiDone:
    pop rbx
    ret
