# World coordinates denote the center of the fox's feet.
.bss
.align 8
platforms: .quad 0
liveMap: .skip STRIDE*64+4
airJump: .long 0
playerX: .long 0
playerY: .long 0
oldY: .long 0
vx: .long 0
vy: .long 0                      # quarter pixels / step
leftward: .long 0
grace: .long 0
ground: .long 0
camera: .long 0
limit: .long 0
spawnX: .long 0
spawnY: .long 0
health: .long 0
shield: .long 0
stars: .long 0
total: .long 0
bank: .long 0
notice: .long 0
flags: .skip 64                   # bits 0..2 stars, bit 3 stomp, bit 4 flag
burstX: .long 0
burstY: .long 0
burstLife: .long 0
.text
setupLevel:
    mov eax,level
    mov rsi,[maps+rax*8]
    mov edi,offset liveMap
0:  mov ecx,STRIDE/4
    rep movsd
    cmp dword ptr [rsi],-1
    jne 0b
    mov dword ptr [rdi],-1
    mov edx,offset liveMap
    mov platforms,rdx
    mov eax,[rdx+4]
    mov spawnY,eax
    mov dword ptr spawnX,104
    xor eax,eax
    mov ticks,eax
    mov stars,eax
    mov total,eax
    mov notice,eax
    mov burstLife,eax
    mov edi,offset flags
    mov ecx,8
    rep stosq
1:  cmp dword ptr [rdx+16],0
    je 2f
    add dword ptr total,3
2:  mov eax,[rdx]
    add eax,[rdx+8]
    sub eax,W
    mov limit,eax
    add rdx,STRIDE
    cmp dword ptr [rdx],-1
    jne 1b
respawn:
    mov eax,spawnX
    mov playerX,eax
    mov eax,spawnY
    mov playerY,eax
    xor eax,eax
    mov vx,eax
    mov vy,eax
    mov shield,eax
    mov jumpBuffer,eax
    mov leftward,eax
    mov dword ptr grace,6
    mov dword ptr airJump,1
    mov dword ptr ground,1
    mov dword ptr health,3
    jmp scroll

# Shared by collision and rendering. r12 = ledge, r13 = index.
# Return center X, bottom Y in eax, edx.
objectPosition:
    mov eax,[r12+8]
    shr eax,1
    add eax,[r12]
    mov edx,[r12+4]
    mov ecx,[r12+12]
    cmp ecx,SIGN
    jne 6f
    add eax,106
6:
    cmp ecx,PORTAL
    jne 1f
    add eax,64
1:  cmp ecx,BEETLE
    je 2f
    cmp ecx,BAT
    jne 4f
    mov edi,ticks
    and edi,63
    sub edi,32
    jns 3f
    neg edi
3:  sub edx,102
    add edx,edi
2:  imul ecx,r13d,39
    add ecx,ticks
    and ecx,127
    sub ecx,64
    jns 5f
    neg ecx
5:  lea eax,[rax+rcx*2-64]
4:  ret

# r14d = star index, three stars in an arc
starPosition:
    mov eax,[r12+8]
    shr eax,1
    add eax,[r12]
    imul ecx,r14d,58
    lea eax,[rax+rcx-58]
    mov edx,[r12+4]
    sub edx,[r12+16]
    cmp r14d,1
    jne 1f
    sub edx,22
1:  ret

update:
    push r12
    push r13
    push r14
    # Elevators move one pixel per tick. Carry a standing rider before
    # integration so the one-way surface test still sees the same floor.
    mov r12,platforms
    mov edx,ticks
    add edx,31
    and edx,64
    shr edx,5
    dec edx
lift:
    cmp dword ptr [r12+20],-1
    jne nextLift
    mov eax,[r12+4]
    add [r12+4],edx
    cmp dword ptr ground,0
    je nextLift
    cmp playerY,eax
    jne nextLift
    mov eax,playerX
    sub eax,[r12]
    add eax,11
    mov ecx,[r12+8]
    add ecx,22
    cmp eax,ecx
    ja nextLift
    add playerY,edx
nextLift:
    add r12,STRIDE
    cmp dword ptr [r12],-1
    jne lift
    .irp timer,shield,notice,burstLife,grace
    cmp dword ptr \timer,0
    je 1f
    dec dword ptr \timer
1:
    .endr
    imul edx,dword ptr direction,6
    mov eax,vx
    cmp eax,edx
    je 2f
    jl 1f
    dec eax
    jmp 2f
1:  inc eax
2:  mov vx,eax
    add eax,playerX
    mov edx,18
    cmp eax,edx
    cmovl eax,edx
    mov edx,limit
    add edx,W-18
    cmp eax,edx
    cmovg eax,edx
    mov playerX,eax
    cmp dword ptr direction,0
    je 3f
    setl byte ptr leftward
3:  cmp dword ptr jumpBuffer,0
    je gravity
    dec dword ptr jumpBuffer
    cmp dword ptr grace,0
    jne groundJump
    cmp dword ptr airJump,0
    je gravity
    mov dword ptr airJump,0
    mov eax,playerX
    mov edx,playerY
    call burst
    mov dword ptr vy,-44
    jmp launched
groundJump:
    mov dword ptr vy,-57
launched:
    mov dword ptr grace,0
    mov dword ptr jumpBuffer,0
    mov edi,1
    call sound
gravity:
    mov eax,vy
    cmp dword ptr jumpHeld,0
    jne 1f
    cmp eax,-25
    jge 1f
    mov eax,-25
1:  add eax,2
    cmp eax,68
    jle 2f
    mov eax,68
2:  mov vy,eax
    sar eax,2
    mov edx,playerY
    mov oldY,edx
    add playerY,eax
    cmp dword ptr playerY,79
    jge 3f
    mov dword ptr playerY,79
    mov dword ptr vy,0
3:
    mov dword ptr ground,0
    cmp dword ptr vy,0
    jl contacts
    mov r12,platforms
land:
    mov eax,[r12]
    cmp eax,-1
    je contacts
    sub eax,11
    mov ecx,playerX
    sub ecx,eax
    mov eax,[r12+8]
    add eax,22
    cmp ecx,eax
    ja nextLand
    mov eax,[r12+4]
    cmp eax,oldY
    jl nextLand
    cmp eax,playerY
    jg nextLand
    mov playerY,eax
    mov dword ptr vy,0
    mov dword ptr ground,1
    mov dword ptr grace,7
    mov dword ptr airJump,1
nextLand:
    add r12,STRIDE
    jmp land
contacts:
    cmp dword ptr playerY,H+60
    jle 1f
    call respawn
    mov edi,4
    call sound
    jmp finishUpdate
1:  mov r12,platforms
    xor r13d,r13d
contactLoop:
    cmp dword ptr [r12],-1
    je finishUpdate
    cmp dword ptr [r12+16],0
    je checkObject
    xor r14d,r14d
starLoop:
    movzx eax,byte ptr [flags+r13]
    bt eax,r14d
    jc nextStar
    call starPosition
    mov ecx,playerX
    sub ecx,eax
    add ecx,30
    cmp ecx,60
    ja nextStar
    mov ecx,playerY
    sub ecx,edx
    add ecx,13
    cmp ecx,70
    ja nextStar
    call burst
    mov ecx,r14d
    mov eax,1
    shl eax,cl
    or [flags+r13],al
    inc dword ptr stars
    mov edi,2
    call sound
nextStar:
    inc r14d
    cmp r14d,3
    jl starLoop
checkObject:
    mov r14d,[r12+12]
    test r14d,r14d
    jz nextContact
    test byte ptr [flags+r13],24
    jnz nextContact
    call objectPosition
    cmp r14d,FLAG
    je checkpoint
    mov ecx,playerX
    sub ecx,eax
    add ecx,33
    cmp ecx,66
    ja nextContact
    mov ecx,playerY
    sub ecx,edx
    cmp r14d,PORTAL
    je reachPortal
    cmp r14d,SPIKES
    je spike
    cmp r14d,BAT
    jg nextContact
    cmp ecx,38
    jg nextContact
    cmp ecx,-34
    jl nextContact
    cmp dword ptr vy,0
    jle hurt
    sub edx,21
    cmp oldY,edx
    jg hurt
    or byte ptr [flags+r13],8
    mov dword ptr airJump,1
    call burst
    mov dword ptr vy,-43
    mov dword ptr grace,0
    mov dword ptr ground,0
    mov edi,5
    call sound
    jmp nextContact
spike:
    cmp ecx,-24
    jl nextContact
    cmp ecx,10
    jg nextContact
hurt:
    cmp dword ptr shield,0
    jne nextContact
    mov edi,4
    call sound
    dec dword ptr health
    jnz 1f
    call respawn
    jmp finishUpdate
1:  mov dword ptr shield,90
    mov dword ptr vy,-32
    mov dword ptr grace,0
    mov dword ptr ground,0
    jmp nextContact
checkpoint:
    cmp playerX,eax
    jl nextContact
    mov spawnX,eax
    mov spawnY,edx
    or byte ptr [flags+r13],16
    mov dword ptr notice,105
    mov dword ptr health,3
    mov edi,3
    call sound
    jmp nextContact
reachPortal:
    cmp ecx,-88
    jl nextContact
    cmp ecx,8
    jg nextContact
    mov eax,stars
    add bank,eax
    mov dword ptr mode,CLEARED
    cmp dword ptr level,2
    jne 1f
    mov dword ptr mode,WON
1:  mov edi,6
    call sound
    jmp finishUpdate
nextContact:
    add r12,STRIDE
    inc r13d
    jmp contactLoop
finishUpdate:
    pop r14
    pop r13
    pop r12
scroll:
    mov eax,playerX
    sub eax,330
    xor edx,edx
    test eax,eax
    cmovl eax,edx
    cmp eax,limit
    cmovg eax,limit
    mov camera,eax
    ret
burst:
    mov burstX,eax
    mov burstY,edx
    mov dword ptr burstLife,18
    ret
