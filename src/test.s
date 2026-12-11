.section .rodata
fileName: .asciz "capture.png"
passed: .asciz "PASS - all three portals reached"
.text
takeCapture:
    mov eax,capture
    dec eax
    jz 1f
    dec eax
    mov level,eax
    call setupLevel
    mov dword ptr mode,PLAY
    cmp dword ptr captureTick,0
    jg testLevel
1:
writeCapture:
    call draw
    mov rdi,renderer
    xor esi,esi
    mov edx,RGBA32
    mov ecx,offset pixels
    mov r8d,W*4
    call SDL_RenderReadPixels
    test eax,eax
    jnz sdlError
    mov dword ptr pngInfo+12,W
    mov dword ptr pngInfo+16,H
    mov edi,offset pngInfo
    mov esi,offset fileName
    xor edx,edx
    mov ecx,offset pixels
    xor r8d,r8d
    xor r9d,r9d
    call png_image_write_to_file
    test eax,eax
    jz pngError
    jmp quit
# Deterministic controller. Each pair is an X trigger and button duration.
.section .rodata
.align 8
routes: .quad first,second,third
first:
    .long 380,13, 772,16, 1260,14, 1610,13, 2040,8, 2420,10
    .long 2930,12, 3340,14, 3640,12, 3920,10, 4350,12, -1
second:
    .long 462,16, 805,14, 1180,15, 1570,13, 2010,14, 2270,10
    .long 2670,10, 3210,15, 3530,13, 3900,10, 4310,14, 4700,16
    .long 5010,15, 5310,10, -1
third:
    .long 258,14, 690,17, 1060,13, 1370,10, 1770,10, 2310,16
    .long 2620,14, 2920,10, 3310,10, 3830,15, 4130,14, 4530,10
    .long 4870,10, 5340,16, 5640,14, 5930,10, -1
logLine: .asciz "level %d tick %d x %d y %d hp %d\n"
failed: .asciz "FAIL - physics or route assertion"
checks: .asciz "PASS - double jump, stomp, damage, checkpoint and recovery"
islandLog: .asciz "Cleared island %d in %d ticks with %d stars\n"
.text
testGame:
    call draw
    mov dword ptr jumpHeld,1
    mov dword ptr jumpBuffer,7
    call update
    cmp dword ptr ground,0
    jne testFail
    mov dword ptr jumpBuffer,7
    call update
    cmp dword ptr airJump,0
    jne testFail
    cmp dword ptr vy,-42
    jne testFail
    # First beetle, at the beginning of its patrol.
    call setupLevel
    mov dword ptr playerX,1116
    mov dword ptr playerY,407
    mov dword ptr vy,30
    call update
    test byte ptr flags+2,8
    jz testFail
    cmp dword ptr vy,0
    jge testFail
    call setupLevel
    mov dword ptr playerX,1116
    call update
    cmp dword ptr health,2
    jne testFail
    mov dword ptr playerX,2376
    mov dword ptr playerY,372
    call update
    cmp dword ptr spawnX,2376
    jne testFail
    mov dword ptr playerX,2600
    mov dword ptr playerY,620
    mov dword ptr vy,16
    call update
    cmp dword ptr playerX,2376
    jne testFail
    cmp dword ptr health,3
    jne testFail
    mov edi,offset checks
    call puts
    mov dword ptr mode,PAUSED
    call draw
testLevel:
    call setupLevel
    mov dword ptr mode,PLAY
    mov dword ptr direction,1
    mov eax,level
    mov r15,[routes+rax*8]
    xor ebx,ebx
testStep:
    inc dword ptr ticks
    mov eax,playerX
    cmp eax,[r15]
    jb 1f
    mov ebx,[r15+4]
    mov dword ptr jumpBuffer,7
    add r15,8
1:  test ebx,ebx
    setnz byte ptr jumpHeld
    jz 2f
    dec ebx
2:  mov ebp,playerX
    call update
    call mixFrame
    mov eax,ticks
    cmp eax,captureTick
    je writeCapture
    cmp playerX,ebp
    jl testFail
    cmp dword ptr ticks,1500
    ja testFail
    test dword ptr ticks,63
    jnz 1f
    call draw
1:  cmp dword ptr mode,PLAY
    je testStep
    cmp dword ptr capture,0
    jne writeCapture
    cmp dword ptr stars,0
    je testFail
    mov edi,offset islandLog
    mov esi,level
    inc esi
    mov edx,ticks
    mov ecx,stars
    xor eax,eax
    call printf
    call draw
    inc dword ptr level
    cmp dword ptr level,3
    jl testLevel
    cmp dword ptr mode,WON
    jne testFail
    mov edi,offset passed
    call puts
    jmp quit
testFail:
    call printState
    mov edi,offset failed
    jmp fail
printState:
    mov edi,offset logLine
    mov esi,level
    mov edx,ticks
    mov ecx,playerX
    mov r8d,playerY
    mov r9d,health
    xor eax,eax
    jmp printf
