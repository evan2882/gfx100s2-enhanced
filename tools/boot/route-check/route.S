// S II 1.20 route observer. Same 0180 entry and Mint post-load timing.
// All new writes after installation are stack saves. No device calls.
.text
.Limage:
.org 0x278
    b .Lprepare
.org 0x300
.Lprepare:
    stp x2, x3, [sp, #-16]!
    stp x4, x5, [sp, #-16]!
    ldr w0, .Lcall
    ldp x1, x2, [x0]
    ldr x3, .Lprefix
    ldr x4, .Lprefix + 8
    eor x1, x1, x3
    eor x2, x2, x4
    orr x1, x1, x2
    cbnz x1, .Lexit
    ldr w0, .Lcave
    mov w1, #LENGTH
.Lempty:
    ldp x2, x3, [x0], #16
    orr x2, x2, x3
    cbnz x2, .Lexit
    sub w1, w1, #16
    cbnz w1, .Lempty
    ldr w0, .Lcave
    adr x1, .Lloaded
    mov w4, #LENGTH
.Lcopy:
    ldp x2, x3, [x1], #16
    stp x2, x3, [x0], #16
#ifdef MENU_TRIAL
    // Skip the first 16 bytes of every subsequent 128-byte slot.
    // This leaves each aligned exception branch and its neighbors intact.
    and x2, x1, #127
    cbnz x2, 2f
    add x1, x1, #16
2:
#endif
    sub w4, w4, #16
    cbnz w4, .Lcopy
    .irp op,dc,ic
    ldr w0, .Lcave
    mov w4, #LENGTH
1:
    .ifc \op,dc
    dc cvau, x0
    .else
    ic ivau, x0
    .endif
    add x0, x0, #64
    sub w4, w4, #64
    cbnz w4, 1b
    dsb sy
    .endr
    isb
#ifdef MENU_TRIAL
    adr x5, .Lexit
    ldr w0, .Learly
    br x0
#else
    ldr w0, .Lcall
    add x0, x0, #4
    ldr w1, .Lafter
    str w1, [x0]
    dc cvau, x0
    dsb sy
    ic ivau, x0
    dsb sy
    isb
#endif
.Lexit:
    ldp x4, x5, [sp], #16
    ldp x2, x3, [sp], #16
    mov w1, wzr
    adr x0, .Limage + 0x12000
    b .Limage + 0x27c

.org 0x3e0
.Lprefix: .word 0x97feeffd, 0x2a0003f8, 0x97ffb286, 0x528000e1
.Lcall:   .word 0x015d2288
.Lcave:   .word 0x016eb500
.Lafter:  .word AFTER
#ifdef MENU_TRIAL
.Learly:  .word EARLY
#endif

// Relocated as one block to section 4. On a successful section 6 load
// check all four instructions and the historical stock palette word.
.org 0x400
.Lloaded:
#ifndef MENU_TRIAL
    cbnz w0, .Lrejoin
    stp x1, x2, [sp, #-16]!
    ldr w1, .Lsite
    ldr x2, [x1, #-8]
    ldr x24, .Lpalette_code
    eor x24, x24, x2
    cbnz x24, .Lrestore
    ldr x2, [x1]
    ldr x24, .Lpalette_code+8
    eor x24, x24, x2
    cbnz x24, .Lrestore
    ldr w2, .Ltarget
    ldr w2, [x2]
    ldr w24, .Lgray
    eor w24, w24, w2
    cbnz w24, .Lrestore
    ldr w2, .Ltint
    str w2, [x1]
    dc cvau, x1
    dsb sy
    ic ivau, x1
    dsb sy
    isb
.Lrestore:
    ldp x1, x2, [sp], #16
.Lrejoin:
    mov w24, w0
    .word REJOIN
.Lsite: .word 0x066fb1d8
.Ltarget: .word 0x06b37d84
.Lgray: .word 0x64b4b4b4
.Ltint: .word TINT
.Lpalette_code: .word 0x91344000, 0x8b334800, 0x38744815, 0x1400000c

// Keep the original read for other entries and alpha. Return a channel
// to the stock palette getter. No persistent storage, pointer chasing,
// or instruction changes in any sensor, USB or movie task.
.org 0x4c0
.Lread:
    sub w21, w19, #29
    cbnz w21, .Loriginal
    ldr w21, .Ltarget
    eor x21, x21, x0
    cbnz x21, .Loriginal
    lsr w21, w20, #2
    cbnz w21, .Loriginal
    sub w21, w20, #3
    cbz w21, .Loriginal
    stp x9, x10, [sp, #-16]!
    stp x11, x12, [sp, #-16]!
    ldr w9, .Lmode
    .macro field off,value,fail
        ldr w21, [x9, #\off]
        sub w21, w21, #\value
        cbnz w21, \fail
    .endm
    field 0x114, 8, .Lviolet
    field 0x11c, 2, .Lviolet
    ldr w11, [x9, #0x668]
    sub w11, w11, #1
#ifdef DETAIL
    // The two out-of-band UHD control rates identify this revision.
    lsr w21, w11, #1
    sub w21, w21, #1
    cbz w21, .Llime
#endif
    lsr w21, w11, #1
    cbnz w21, .Lviolet
    ldr w10, [x9, #0x6e8]
    sub w10, w10, #1
    lsr w21, w10, #2
#ifdef DETAIL
    cbnz w21, .Lwhite
#else
    cbnz w21, .Lrose
#endif
    lsr w10, w10, #1
    cbnz w10, .Lwide
    mov w12, #792
    mov w21, #379
    b .Lids
.Lwide:
    ldr w12, .Lwide0
    mov w21, #367
.Lids:
    add w12, w12, w11, lsl #1
    sub w21, w21, w11
    ldr w11, .Lccd
    ldr w11, [x11]
    eor w21, w21, w11
#ifdef DETAIL
    // Keep both comparisons. A different descriptor can select the
    // same receiver. No media fields or additional addresses are read.
    ldr w11, .Lindex
    ldr w11, [x11]
    eor w12, w12, w11
    cbnz w21, .Lother_ccd
    cbnz w12, .Lother_descriptor
    cbz w10, .Lorange
    b .Lcyan
.Lother_descriptor:
    cbz w10, .Lyellow
    adr x10, .Lmint_rgb
    b .Lcomponent
.Lother_ccd:
    cbz w12, .Lrose
    adr x10, .Lred_rgb
    b .Lcomponent
.Lwhite:
    adr x10, .Lwhite_rgb
    b .Lcomponent
.Llime:
    adr x10, .Llime_rgb
    b .Lcomponent
#else
    cbnz w21, .Lrose
    ldr w11, .Lindex
    ldr w11, [x11]
    eor w21, w12, w11
    cbnz w21, .Lrose
    cbz w10, .Lorange
    ldr w11, .Lssd
    ldr w21, [x11]
    sub w21, w21, #4
    cbnz w21, .Lcyan
    field 0,45,.Lyellow
    field 0x660,1,.Lyellow
    field 0x680,0,.Lyellow
    field 0x68c,2,.Lyellow
    field 0x69c,2,.Lyellow
    ldr w11, .Lmovie
    ldr x11, [x11]
    eor x11, x11, x9
    cbnz x11, .Lyellow
    adr x10, .Ldriver
    mov w12, #7
.Lcheck:
    ldp w9,w11,[x10],#8
    ldr w21,[x9]
    eor w21,w21,w11
    cbnz w21,.Lyellow
    sub w12,w12,#1
    cbnz w12,.Lcheck
    adr x10, .Lmint_rgb
    b .Lcomponent
#endif
.Lviolet:
    adr x10, .Lviolet_rgb
    b .Lcomponent
.Lrose:
    adr x10, .Lrose_rgb
    b .Lcomponent
.Lorange:
    adr x10, .Lorange_rgb
    b .Lcomponent
.Lcyan:
    adr x10, .Lcyan_rgb
    b .Lcomponent
.Lyellow:
    adr x10, .Lyellow_rgb
.Lcomponent:
    ldrb w21, [x10, w20, uxtw]
    ldp x11, x12, [sp], #16
    ldp x9, x10, [sp], #16
    b .Lreturn
.org 0x640
.Loriginal:
    ldrb w21, [x0, w20, uxtw]
.Lreturn:
    .word RETURN_RGB
.Ldriver:
    .word 0x028d8528,2, 0x028bc858,1, 0x020401c0,4, 0x023b8238,2
    .word 0x023af9fc,2, 0x0245c5e0,1, 0x02999b40,0
.Lmode:   .word 0x0297bfc0
.Lindex:  .word 0x027d8db8
.Lccd:    .word 0x061e2e30
.Lwide0:  .word 72584
.Lssd:    .word 0x0286c118
.Lmovie:  .word 0x0458a3d8
.Lviolet_rgb: .byte 166, 130, 248, 0
.Lrose_rgb:   .byte 246, 90, 157, 0
.Lorange_rgb: .byte 251, 139, 60, 0
.Lcyan_rgb:   .byte 73, 193, 245, 0
.Lyellow_rgb: .byte 247, 219, 70, 0
.Lmint_rgb:   .byte 84, 227, 183, 0
#ifdef DETAIL
.Lred_rgb:    .byte 251, 44, 40, 0
.Lwhite_rgb:  .byte 255, 255, 255, 0
.Llime_rgb:   .byte 175, 245, 45, 0
#endif
.org 0x6c0
#endif
