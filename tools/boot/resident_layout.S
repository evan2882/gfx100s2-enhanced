// Loader-facing portion of the offline S II 1.20 integration.
// Keep the tested post-decode copier, including the reserved vector words.
#define MENU_TRIAL 1
#include "route-check/route.S"

// The original caller consumes w0 and w24. Preserve flags and all other
// registers. Only a successful section load can publish the new rows.
    cbnz w0, late_return
    stp x0, x1, [sp, #-16]!
    stp x2, x3, [sp, #-16]!
    stp x4, x5, [sp, #-16]!
    stp x6, x7, [sp, #-16]!
    stp x8, x30, [sp, #-16]!
    adr x0, late_plan
    bl apply_plan
    ldp x8, x30, [sp], #16
    ldp x6, x7, [sp], #16
    ldp x4, x5, [sp], #16
    ldp x2, x3, [sp], #16
    ldp x0, x1, [sp], #16
late_return:
    mov w24, w0
late_rejoin:
    .word REJOIN

// Invoked on core 0 after S4. x5 holds the continuation of the original
// copier, which already saves x2..5 and reconstructs x0 and x1.
early:
    stp x5, x6, [sp, #-16]!
    stp x7, x8, [sp, #-16]!
    stp x29, x30, [sp, #-16]!
    adr x0, early_plan
    bl apply_plan
    ldp x29, x30, [sp], #16
    ldp x7, x8, [sp], #16
    ldp x5, x6, [sp], #16
    br x5

.org 0x480
middle:
    cbnz w0, middle_return
    stp x0, x1, [sp, #-16]!
    stp x2, x3, [sp, #-16]!
    stp x4, x5, [sp, #-16]!
    stp x6, x7, [sp, #-16]!
    stp x8, x30, [sp, #-16]!
    adr x0, middle_plan
    bl apply_plan
    ldp x8, x30, [sp], #16
    ldp x6, x7, [sp], #16
    ldp x4, x5, [sp], #16
    ldp x2, x3, [sp], #16
    ldp x0, x1, [sp], #16
middle_return:
    mov w24, w0
middle_rejoin:
    .word REJOIN5

// Each descriptor contains the base, word count, rolling sum and number
// of writes. Validate staging BEFORE dereferencing any staged pointer.
// The tail of each list contains check-only records. Cache maintenance
// completes before a dependent branch, descriptor or new row is visible.
apply_plan:
    ldp w1, w2, [x0]
    ldp w3, w4, [x0, #8]
    mov x5, x1
    mov w6, w2
    mov w7, wzr
sum_loop:
    ldr w8, [x5], #4
    ror w7, w7, #7
    add w7, w7, w8
    sub w6, w6, #1
    cbnz w6, sum_loop
    eor w7, w7, w3
    cbnz w7, skip
    mov x5, x1
guard_loop:
    ldp w6, w7, [x5]
    ldr w8, [x6]
    eor w7, w7, w8
    cbnz w7, skip
    add x5, x5, #12
    sub w2, w2, #3
    cbnz w2, guard_loop
publish:
    ldr w6, [x1]
    ldr w7, [x1, #8]
    str w7, [x6]
    dc cvau, x6
    dsb sy
    ic ivau, x6
    dsb sy
    isb
    add x1, x1, #12
    sub w4, w4, #1
    cbnz w4, publish
skip:
    ret
.p2align 4
early_plan: .word START4, COUNT4, SUM4, WRITE4
middle_plan: .word START5, COUNT5, SUM5, WRITE5
late_plan:  .word START6, COUNT6, SUM6, WRITE6
.p2align 6
