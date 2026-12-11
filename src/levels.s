# Ledges are one-way surfaces. X and width in 48px tiles, Y in pixels.
# Depth 0 floats, 1 extends down to the floor, -1 rides an elevator.
.equ BEETLE,4
.equ BAT,5
.equ SPIKES,11
.equ PORTAL,12
.equ FLAG,13
.equ SIGN,14
.equ FLOWERS,15
.equ STRIDE,24
.macro ledge x,y,w,kind=0,stars=0,depth=0
    .long 48*\x,\y,48*\w,\kind,\stars,\depth
.endm
.section .rodata
ridge: .asciz "WINDMILL RIDGE"
grove: .asciz "MAPLE FALLS"
peak:  .asciz "AURORA PEAK"
.align 8
names: .quad ridge,grove,peak
maps:  .quad map1,map2,map3
map1:
    ledge 0,444,10,SIGN,54,1
    ledge 12,372,6,FLOWERS,66
    ledge 19,444,10,BEETLE,80,1
    ledge 22,274,4,0,54
    ledge 31,352,5
    ledge 38,284,6,FLOWERS,60
    ledge 46,372,7,FLAG,0,1
    ledge 55,432,9,BEETLE,114,1
    ledge 66,360,5,0,56
    ledge 73,288,4
    ledge 79,222,4,0,54
    ledge 85,336,8,BEETLE,110
    ledge 95,420,9,PORTAL,0,1
    .long -1
map2:
    ledge 0,428,10,SIGN,56,1
    ledge 11,354,6,SPIKES,114
    ledge 20,274,5,0,60
    ledge 27,396,8,BAT,54,1
    ledge 30,210,4,0,54
    ledge 37,318,5,0,0,-1
    ledge 44,226,5,BEETLE,110
    ledge 52,322,6,FLAG
    ledge 60,424,9,SPIKES,112,1
    ledge 71,322,4
    ledge 78,250,5,BAT
    ledge 85,352,5,0,54
    ledge 92,428,8,BEETLE,122,1
    ledge 102,316,4,0,54,-1
    ledge 108,238,4
    ledge 115,350,8,PORTAL,0,1
    .long -1
map3:
    ledge 0,432,7,SIGN,0,1
    ledge 10,352,4,0,60,-1
    ledge 17,276,6,SPIKES,114
    ledge 26,204,4,0,56
    ledge 33,326,6,BAT
    ledge 42,420,7,BEETLE,120,1
    ledge 51,304,4,0,60
    ledge 57,212,5,SPIKES
    ledge 65,328,6,FLAG
    ledge 74,424,8,BAT,56,1
    ledge 77,236,4,0,60
    ledge 84,320,4,0,0,-1
    ledge 91,244,5,BEETLE,112
    ledge 99,348,4
    ledge 106,428,7,SPIKES,122,1
    ledge 115,312,4,0,0,-1
    ledge 122,232,4,0,60
    ledge 129,340,8,PORTAL,0,1
    .long -1
.text
