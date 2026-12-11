.section .rodata
# Pixel source rectangles in the GPT Image atlas
.align 16
sprites:
    .long 16,32,280,270, 318,44,299,258, 636,44,291,261, 951,12,284,250
    .long 24,358,268,228, 312,379,318,189, 670,348,230,237, 985,378,227,197
    .long 25,641,260,275, 338,640,267,278, 655,624,263,294, 956,715,281,205
    .long 0,947,311,294, 347,951,268,295, 655,971,269,273, 950,1014,280,198
    .long 48,779,214,113, 369,787,205,111, 681,779,206,115
    .long 39,711,232,186, 355,713,234,185, 670,719,227,180
full: .long 0,0,W,H
sizes:
    .long 0,0,0,0,0,0,0,0, 50,43,70,43,0,0,0,0
    .long 0,0,0,0,0,0,54,37, 128,118,72,78,60,60,46,34
rays: .long -3,0, 3,0, 0,-3, 0,3, -2,-2, 2,-2, -2,2, 2,2
.bss
.align 16
dst: .skip 16
src: .skip 16
.text

# (index, x, y, width, height, flip)
sprite:
    mov dst,esi
    mov dst+4,edx
    mov dst+8,ecx
    mov dst+12,r8d
    shl edi,4
    lea rsi,[sprites+rdi]
    mov rdi,art
    mov edx,offset dst
    test r9d,r9d
    jnz 1f
    mov rcx,rdx
    mov rdx,rsi
    mov rsi,rdi
    mov rdi,renderer
    jmp SDL_RenderCopy
1:  mov rcx,rdx
    mov rdx,rsi
    mov rsi,rdi
    mov rdi,renderer
    pxor xmm0,xmm0
    xor r8d,r8d
    jmp SDL_RenderCopyEx

# (x, y, width, height, 0xRRGGBBAA)
rect:
    mov dst,edi
    mov dst+4,esi
    mov dst+8,edx
    mov dst+12,ecx
    mov edi,r8d
    sub rsp,8
    call color
    add rsp,8
    mov rdi,renderer
    mov esi,offset dst
    jmp SDL_RenderFillRect
color:
    movzx r8d,dil
    shr edi,8
    movzx ecx,dil
    shr edi,8
    movzx edx,dil
    shr edi,8
    mov esi,edi
    mov rdi,renderer
    jmp SDL_SetRenderDrawColor

.macro box x,y,w,h,c
    mov edi,\x
    mov esi,\y
    mov edx,\w
    mov ecx,\h
    mov r8d,\c
    call rect
.endm

draw:
    push rbx
    push r12
    push r13
    push r14
    push r15
    mov edi,0x101630ff
    call color
    mov rdi,renderer
    call SDL_RenderClear
    imul eax,dword ptr camera,512
    xor edx,edx
    div dword ptr limit
    mov src,eax
    imul eax,dword ptr level,418
    add eax,3
    mov src+4,eax
    mov dword ptr src+8,734
    mov dword ptr src+12,412
    mov rdi,renderer
    mov rsi,sky
    mov edx,offset src
    mov ecx,offset full
    call SDL_RenderCopy
    mov r12,platforms
    xor r13d,r13d
drawLedge:
    mov r15d,[r12]
    cmp r15d,-1
    je drawFox
    sub r15d,camera
    cmp r15d,W
    jg advance
    mov eax,r15d
    add eax,[r12+8]
    cmp eax,0
    jl advance
    mov r14d,r15d
    mov ebx,[r12+4]
    # Solid inset keeps the edges legible against bright skies.
    lea edi,[r15+1]
    mov esi,ebx
    mov edx,[r12+8]
    sub edx,2
    mov ecx,36
    cmp dword ptr [r12+20],1
    jne 1f
    mov ecx,200
1:  mov r8d,0x241836ff
    call rect
tile:
    cmp r14d,-52
    jl tileNext
    cmp r14d,W
    jg objects
    cmp dword ptr [r12+20],1
    jne cap
    lea ebx,[rbx+31]
soil:
    mov edi,level
    add edi,16
    mov esi,r14d
    mov edx,ebx
    mov ecx,48
    mov r8d,32
    xor r9d,r9d
    call sprite
    add ebx,32
    cmp ebx,H
    jl soil
    mov ebx,[r12+4]
cap:
    mov edi,level
    add edi,19
    mov esi,r14d
    lea edx,[rbx-2]
    mov ecx,48
    mov r8d,35
    xor r9d,r9d
    call sprite
tileNext:
    add r14d,48
    mov eax,r14d
    sub eax,r15d
    cmp eax,[r12+8]
    jl tile
objects:
    # Taller clumps at the outer edges break up the repeated tile pattern.
    mov edi,level
    add edi,8
    lea esi,[r15-2]
    lea edx,[rbx-14]
    mov ecx,50
    mov r8d,52
    xor r9d,r9d
    call sprite
    mov edi,level
    add edi,8
    mov esi,[r12+8]
    lea esi,[r15+rsi-48]
    lea edx,[rbx-14]
    mov ecx,50
    mov r8d,52
    mov r9d,1
    call sprite
    cmp dword ptr [r12+20],1
    jne 1f
    # Fade the deep soil toward purple as it recedes below the turf.
    add ebx,39
    mov r14d,0x150f3628
soilShade:
    box r15d,ebx,[r12+8],24,r14d
    add ebx,24
    add r14d,26
    cmp ebx,H
    jl soilShade
    jmp drawObject
1:  cmp dword ptr [r12+20],-1
    jne drawObject
    # Two glowing thrusters identify platforms that move.
    lea r14d,[r15+26]
    mov ebx,2
thruster:
    mov eax,[r12+4]
    add eax,36
    box r14d,eax,32,5,0x1e183aff
    mov eax,[r12+4]
    add eax,41
    lea edi,[r14+5]
    mov ecx,ticks
    and ecx,7
    add ecx,4
    mov esi,eax
    mov edx,22
    mov r8d,0x61f6ffe0
    call rect
    mov r14d,[r12+8]
    lea r14d,[r15+r14-58]
    dec ebx
    jnz thruster
drawObject:
    test byte ptr [flags+r13],8
    jnz drawStars
    mov ebx,[r12+12]
    test ebx,ebx
    jz drawStars
    call objectPosition
    mov esi,eax
    sub esi,camera
    mov ecx,[sizes+rbx*8]
    mov r8d,[sizes+rbx*8+4]
    xor r9d,r9d
    cmp ebx,BAT
    jg 2f
    imul edi,r13d,39
    add edi,ticks
    shr edi,6
    and edi,1
    mov r9d,edi
    cmp ebx,BAT
    jne 2f
    test dword ptr ticks,8
    jz 2f
    sub r8d,9
2:  mov edi,ecx
    shr edi,1
    sub esi,edi
    sub edx,r8d
    mov edi,ebx
    call sprite
drawStars:
    cmp dword ptr [r12+16],0
    je advance
    xor r14d,r14d
1:  movzx eax,byte ptr [flags+r13]
    bt eax,r14d
    jc 3f
    call starPosition
    mov esi,eax
    sub esi,camera
    sub esi,17
    sub edx,21
    imul eax,r14d,7
    add eax,ticks
    and eax,31
    sub eax,16
    jns 2f
    neg eax
2:  shr eax,1
    add edx,eax
    mov edi,6
    mov ecx,34
    mov r8d,34
    xor r9d,r9d
    call sprite
3:  inc r14d
    cmp r14d,3
    jl 1b
advance:
    add r12,STRIDE
    inc r13d
    jmp drawLedge
drawFox:
    test dword ptr shield,4
    jnz particles
    mov esi,playerX
    sub esi,camera
    sub esi,37
    mov edx,playerY
    sub edx,57
    mov edi,3
    cmp dword ptr ground,0
    je 2f
    xor edi,edi
    cmp dword ptr vx,0
    jne 1f
    test dword ptr ticks,32
    jz 2f
    add edx,2
    jmp 2f
1:  mov edi,ticks
    shr edi,3
    and edi,1
    inc edi
2:  mov ecx,66
    mov r8d,59
    mov r9d,leftward
    test r9d,r9d
    jz 3f
    add esi,8
3:  call sprite
particles:
    cmp dword ptr burstLife,0
    je interface
    mov ebx,18
    sub ebx,burstLife
    xor r12d,r12d
1:  mov edi,[rays+r12*8]
    imul edi,ebx
    add edi,burstX
    sub edi,camera
    mov esi,[rays+r12*8+4]
    imul esi,ebx
    add esi,burstY
    mov edx,burstLife
    shr edx,2
    add edx,2
    mov ecx,edx
    mov r8d,0xffeb77ff
    call rect
    inc r12d
    cmp r12d,8
    jb 1b
interface:
    call ui
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret
