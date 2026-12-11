# SDL queued audio, mono signed 16-bit PCM. Two triangle oscillators
# play a little arpeggio and bass line. A pulse voice handles effects.
.section .rodata
tune:
    .short 523,659,784,988,880,784,659,392
    .short 440,523,659,784,659,523,494,392
    .short 349,440,523,659,784,659,523,440
    .short 392,494,587,784,988,784,587,494
bass: .short 131,110,87,98
# start Hz, change per frame, duration in frames
effects:
    .long 0,0,0, 260,36,13, 900,60,8, 520,32,21
    .long 330,-13,21, 200,35,7, 392,18,45
.bss
.align 16
spec: .skip 32
samples: .skip 1600
device: .long 0
muted: .long 0
beat: .long 0
phase: .long 0
lowPhase: .long 0
fxPhase: .long 0
fxPitch: .long 0
fxSlide: .long 0
fxLen: .long 0
.text
audioInit:
    sub rsp,8
    mov edi,16
    call SDL_InitSubSystem
    test eax,eax
    jnz 1f
    mov dword ptr spec,48000
    mov word ptr spec+4,0x8010
    mov byte ptr spec+6,1
    mov word ptr spec+8,1024
    xor edi,edi
    xor esi,esi
    mov edx,offset spec
    xor ecx,ecx
    xor r8d,r8d
    call SDL_OpenAudioDevice
    mov device,eax
    test eax,eax
    jz 1f
    mov edi,eax
    xor esi,esi
    call SDL_PauseAudioDevice
1:  add rsp,8
    ret
sound:
    imul edi,12
    mov eax,[effects+rdi]
    mov fxPitch,eax
    mov eax,[effects+rdi+4]
    mov fxSlide,eax
    mov eax,[effects+rdi+8]
    mov fxLen,eax
    ret
mixFrame:
    mov edi,device
    test edi,edi
    jz 9f
    sub rsp,8
    call SDL_GetQueuedAudioSize
    add rsp,8
    cmp eax,6400
    ja 9f
    mov eax,beat
    mov edx,eax
    shr eax,4
    add eax,level
    and eax,31
    movzx r8d,word ptr [tune+rax*2]
    shr eax,3
    movzx r9d,word ptr [bass+rax*2]
    imul r8d,89478
    imul r9d,89478
    and edx,15
    mov esi,17
    sub esi,edx
    inc dword ptr beat
    imul r10d,dword ptr fxPitch,89478
    xor ecx,ecx
1:  add phase,r8d
    mov eax,phase
    sar eax,24
    cdq
    xor eax,edx
    sub eax,64
    imul eax,esi
    add lowPhase,r9d
    mov edi,lowPhase
    sar edi,24
    mov edx,edi
    sar edx,31
    xor edi,edx
    lea eax,[rax+rdi*8-512]
    cmp dword ptr fxLen,0
    je 2f
    add fxPhase,r10d
    mov edi,fxPhase
    sar edi,31
    and edi,3600
    lea eax,[rax+rdi-1800]
2:  cmp dword ptr muted,0
    je 3f
    xor eax,eax
3:  mov [samples+rcx*2],ax
    inc ecx
    cmp ecx,800
    jb 1b
    cmp dword ptr fxLen,0
    je 4f
    dec dword ptr fxLen
    mov eax,fxSlide
    add fxPitch,eax
4:  mov edi,device
    mov esi,offset samples
    mov edx,1600
    jmp SDL_QueueAudio
9:  ret
