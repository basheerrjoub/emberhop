# Emberhop | GNU as, AMD64 System V ABI
.intel_syntax noprefix
.equ W,960
.equ H,540
.equ TITLE,0
.equ PLAY,1
.equ PAUSED,2
.equ CLEARED,3
.equ WON,4
.equ RGBA32,0x16762004      # SDL_PIXELFORMAT_ABGR8888 on little-endian

.section .rodata
windowTitle: .asciz "Emberhop"
filterName:  .asciz "SDL_RENDER_SCALE_QUALITY"
linear:      .asciz "linear"
testOpt:     .asciz "--test"
captureOpt:  .asciz "--capture"
skyPNG:      .incbin "assets/skies.png"
skyEnd:
artPNG:      .incbin "assets/sprites.png"
artEnd:

.bss
.align 16
pngInfo: .skip 112
pixels: .skip 1254*1254*4
event: .skip 64
window: .quad 0
renderer: .quad 0
sky: .quad 0
art: .quad 0
lastTime: .long 0
elapsed: .long 0
mode: .long 0
level: .long 0
ticks: .long 0
direction: .long 0
jumpHeld: .long 0
jumpBuffer: .long 0
fullscreen: .long 0
testing: .long 0
capture: .long 0
captureTick: .long 0

.text
.global _start
_start:
    cmp qword ptr [rsp],2
    jb 1f
    mov rdi,[rsp+16]
    mov esi,offset testOpt
    call strcmp
    test eax,eax
    jnz 2f
    inc dword ptr testing
    jmp 1f
2:  mov rdi,[rsp+16]
    mov esi,offset captureOpt
    call strcmp
    test eax,eax
    jnz 1f
    inc dword ptr capture
    cmp qword ptr [rsp],3
    jb 1f
    mov rdi,[rsp+24]
    call atoi
    cmp eax,3
    ja 1f
    mov capture,eax
    inc dword ptr capture
    cmp qword ptr [rsp],4
    jb 1f
    mov rdi,[rsp+32]
    call atoi
    mov captureTick,eax
1:  mov edi,0x20
    call SDL_Init
    test eax,eax
    jnz sdlError
    mov edi,offset filterName
    mov esi,offset linear
    call SDL_SetHint
    mov edi,offset windowTitle
    mov esi,0x2fff0000
    mov edx,esi
    mov ecx,W
    mov r8d,H
    mov r9d,0x20
    cmp dword ptr testing,0
    jne 2f
    cmp dword ptr capture,0
    je 3f
2:  mov r9d,8
3:  call SDL_CreateWindow
    test rax,rax
    jz sdlError
    mov window,rax
    mov rdi,rax
    mov esi,-1
    xor edx,edx
    call SDL_CreateRenderer
    test rax,rax
    jz sdlError
    mov renderer,rax
    mov rdi,rax
    mov esi,W
    mov edx,H
    call SDL_RenderSetLogicalSize
    mov rdi,renderer
    mov esi,1
    call SDL_SetRenderDrawBlendMode
    mov edi,offset skyPNG
    mov esi,skyEnd-skyPNG
    call loadTexture
    mov sky,rax
    mov edi,offset artPNG
    mov esi,artEnd-artPNG
    call loadTexture
    mov art,rax
    call setupLevel
    cmp dword ptr capture,0
    jne takeCapture
    call audioInit
    cmp dword ptr testing,0
    jne testGame
    call SDL_GetTicks
    mov lastTime,eax

# Fixed 60 Hz simulation. Accumulate thousandths of a frame.
frame:
    mov edi,offset event
    call SDL_PollEvent
    test eax,eax
    jz clockUpdate
    mov eax,event
    cmp eax,0x100
    je quit
    cmp eax,0x200
    jne 1f
    cmp byte ptr event+12,13   # lost focus
    jne frame
    cmp dword ptr mode,PLAY
    jne frame
    mov dword ptr mode,PAUSED
    jmp frame
1:  cmp eax,0x300
    jne frame
    cmp byte ptr event+13,0
    jne frame
    mov eax,event+16           # SDL scancode
    cmp eax,41                 # Esc
    je escape
    cmp eax,68                 # F11
    je toggleScreen
    cmp eax,16                 # M
    je toggleMusic
    cmp eax,19                 # P
    je pause
    cmp eax,21                 # R
    je restart
    cmp eax,40                 # Enter
    je accept
    cmp eax,44                 # Space
    je jumpKey
    cmp eax,26
    je jumpKey
    cmp eax,82
    jne frame
jumpKey:
    cmp dword ptr mode,PLAY
    jne accept
    mov dword ptr jumpBuffer,7
    jmp frame
escape:
    cmp dword ptr mode,TITLE
    je quit
    cmp dword ptr mode,PAUSED
    jne pause
    mov dword ptr mode,TITLE
    mov dword ptr level,0
    call setupLevel
    jmp frame
toggleScreen:
    xor dword ptr fullscreen,0x1001
    mov rdi,window
    mov esi,fullscreen
    call SDL_SetWindowFullscreen
    jmp frame
toggleMusic:
    xor dword ptr muted,1
    jmp frame
pause:
    cmp dword ptr mode,PLAY
    jne 1f
    mov dword ptr mode,PAUSED
    jmp frame
1:  cmp dword ptr mode,PAUSED
    jne frame
    jmp resume
accept:
    cmp dword ptr mode,PLAY
    je frame
    cmp dword ptr mode,PAUSED
    je resume
    cmp dword ptr mode,CLEARED
    jne 1f
    inc dword ptr level
    jmp startStage
1:  mov dword ptr level,0
    mov dword ptr bank,0
    jmp startStage
restart:
    cmp dword ptr mode,PLAY
    je startStage
    cmp dword ptr mode,PAUSED
    jne frame
startStage:
    call setupLevel
    mov edi,3
    call sound
resume:
    mov dword ptr mode,PLAY
    jmp frame
clockUpdate:
    call SDL_GetTicks
    mov edx,lastTime
    mov lastTime,eax
    sub eax,edx
    cmp eax,100
    jbe 1f
    mov eax,100
1:  imul eax,60
    add elapsed,eax
    cmp dword ptr elapsed,1000
    jae readKeys
    mov edi,1
    call SDL_Delay
    jmp frame
readKeys:
    xor edi,edi
    call SDL_GetKeyboardState
    movzx ecx,byte ptr [rax+7]
    or cl,[rax+79]
    movzx edx,byte ptr [rax+4]
    or dl,[rax+80]
    sub ecx,edx
    mov direction,ecx
    movzx ecx,byte ptr [rax+44]
    or cl,[rax+26]
    or cl,[rax+82]
    mov jumpHeld,ecx
simulate:
    sub dword ptr elapsed,1000
    cmp dword ptr mode,PAUSED
    je 1f
    inc dword ptr ticks
    cmp dword ptr mode,PLAY
    jne 1f
    call update
1:  call mixFrame
    cmp dword ptr elapsed,1000
    jae simulate
    call draw
    mov rdi,renderer
    call SDL_RenderPresent
    jmp frame

# libpng simplified API -> RGBA SDL static texture, one shared scratch buffer
loadTexture:
    sub rsp,8
    mov rdx,rsi
    mov rsi,rdi
    mov edi,offset pngInfo
    mov qword ptr pngInfo,0
    mov dword ptr pngInfo+8,1
    call png_image_begin_read_from_memory
    test eax,eax
    jz pngError
    mov dword ptr pngInfo+20,3
    mov edi,offset pngInfo
    xor esi,esi
    mov edx,offset pixels
    xor ecx,ecx
    xor r8d,r8d
    call png_image_finish_read
    test eax,eax
    jz pngError
    mov rdi,renderer
    mov esi,RGBA32
    xor edx,edx
    mov ecx,1254
    mov r8d,1254
    call SDL_CreateTexture
    test rax,rax
    jz sdlError
    mov [rsp],rax
    mov rdi,rax
    xor esi,esi
    mov edx,offset pixels
    mov ecx,1254*4
    call SDL_UpdateTexture
    test eax,eax
    jnz sdlError
    mov rdi,[rsp]
    mov esi,1
    call SDL_SetTextureBlendMode
    pop rax
    ret
pngError:
    mov edi,offset pngInfo+36
    jmp fail
sdlError:
    call SDL_GetError
    mov rdi,rax
fail:
    call puts
    mov edi,1
    call exit
quit:
    call SDL_Quit
    xor edi,edi
    call exit
.include "src/levels.s"
.include "src/physics.s"
.include "src/render.s"
.include "src/font.s"
.include "src/audio.s"
.include "src/test.s"
.section .note.GNU-stack,"",@progbits
