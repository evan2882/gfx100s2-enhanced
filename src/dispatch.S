#define STATE 0x1e02800
#define POLL_LIMIT 65535
#define TIMEOUT 2000
#define BUS_LIMIT 65536

.text
.p2align 2
.macro addr reg, value
    movz \reg, #(\value & 65535)
    movk \reg, #(\value >> 16), lsl #16
.endm
.macro call target
    addr x16, \target
    blr x16
.endm
.macro jump target
    addr x16, \target
    br x16
.endm
.macro phase reg
    addr \reg, STATE
.endm


.global menu,selected,copied,gains,arm,register,ready,wait,unregister,driver_result,caller_check,on_frame,on_dispatch,finish_command,submit_write,submit_read,submit_batch,poll_write,poll_read,poll_batch,compare,command_result,first_owner,second_owner,deadline,gain_slot,aux1,aux0,aux2,panel,phy_clear,phy_wait,drain_poll,driver_tail,drain_done,drain_release,stamp

// Test only. Scratch and owner bits belong to this emulated invocation.
// Caller initialises the experiment explicitly in its private snapshot.
.macro expect loc, n
    addr x8, \loc
    ldr w9, [x8]
    cmp w9, #\n
    b.ne stock_call
.endm
arm:
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.eq review_call
    ldr w10,[x0,#36]
    cmp w10,#325
    b.ne other_request
    cbnz w9,deny
    add x10,x8,#32
    ldaxr w9,[x10]
    cbz w9,unarmed
    stlxr w9,wzr,[x10]
    cbnz w9,deny
    stp x0,x1,[sp,#-48]!
    stp x2,x3,[sp,#16]
    str x30,[sp,#32]
    bl allow
    mov w9,w0
    ldp x2,x3,[sp,#16]
    ldr x30,[sp,#32]
    ldp x0,x1,[sp],#48
    phase x8
    str w9,[x8,#264]
    cbz w9,go_once
    b deny
other_request:
    cmp w10,#377
    b.ne stock_call
    ldr w9,[x8,#344]
    add w9,w9,#1
    str w9,[x8,#344]
    b stock_call
unarmed:
    clrex
deny:
    str x30,[x8,#48]
    b closed
go_once:
    add x11,x8,#352
    mov w12,#0
save_operand:
    ldr x9,[x0,x12]
    str x9,[x11,x12]
    add w12,w12,#8
    cmp w12,#112
    b.ne save_operand
    mov w9,#1
    stlr w9,[x8]
    stp x0,x30,[x8,#40]
    adr x30,driver_tail
stock_call:
    b r17_34c9fec
return:
    ret

// Driver tail, reached only via the armed private operand. Execute one
// fallback with the original pointer. No release or registration on error.
driver_tail:
    phase x8
    ldr x30,[x8,#48]
    ldr w9,[x8,#4]
    cbnz w9,failed
    cbnz w0,closed
    mov w9,#2
    str w9,[x8]
    ret
failed:
    cmp w9,#7
    b.eq check_owner
    cmp w9,#8
    b.eq check_owner
    cmp w9,#3
    b.eq check_owner
    cmp w9,#4
    b.ne closed
check_owner:
    addr x10,0x05c1bc18
    ldr w10,[x10]
    cbnz w10,closed
    ldr w10,[x8,#8]
    cbnz w10,closed
    ldr w10,[x8,#16]
    cbnz w10,closed
    ldr w10,[x8,#24]
    cbnz w10,closed
    addr x10,0x25f4a8c
    ldr w10,[x10]
    cbnz w10,closed
    addr x10,0x05e8a788
    ldr x10,[x10]
    cbnz x10,closed
    ldr x0,[x8,#40]
    ldr w10,[x0,#36]
    cmp w10,#325
    b.ne closed
    str w9,[x8,#24]
    str w9,[x8,#256]
    str wzr,[x8,#4]
    str wzr,[x8,#12]
    mov x1,#0
    mov x2,#0
    mov x3,#1
    adr x30,driver_tail
    b r17_34c9fec
closed:
    mov w10,#3
    str w10,[x8]
    mov w0,#0x81
    ret

// Never replace a standby descriptor. Only guard the exact return from
// this movie. A second failed transfer must not schedule a third setup.
review_call:
    ldr w10,[x8,#308]
    ldr w9,[x0,#36]
    cmp w9,#325
    b.eq deny
    ldr w9,[x8,#24]
    cmp w9,#99
    b.eq stock_call
    expect 0x061e2e30,325
check_standby:
    ldr w9,[x0,#36]
    cmp w9,#377
    b.ne stock_call
    expect 0x06197d00,13
    expect 0x061ec420,3
    expect 0x061ec464,377
    expect 0x05ffe278,0
    expect 0x027d92b4,377
    cbz w10,stock_call
    ldr w9,[x8,#8]
    cmp w9,w10
    b.ne stock_call
    addr x8,0x061e2f58
    ldr w9,[x8]
    cmp w9,w10
    b.ne stock_call
    phase x8
    mov w9,#99
    str w9,[x8,#24]
    mov w9,#1
    str w9,[x8]
    str wzr,[x8,#116]
    str wzr,[x8,#124]
    stp x0,x30,[x8,#40]
    adr x30,driver_tail
    b r17_34c9fec

// The original caller ignores a nonzero driver result. Skip its normal
// setup work on a failed protected call. Observe the outer caller in the VM.
caller_check:
    phase x8
    ldr w9,[x8]
    cmp w9,#3
    b.ne caller_normal
    cmp w0,#0x81
    b.ne caller_normal
    ldr x9,[x8,#48]
    cmp x30,x9
    b.ne caller_normal
    str w0,[x8,#188]
    b r17_3490a18
caller_normal:
    ldrsh w25,[x22,#0x1b9c]
    b r17_3490914

register:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.eq check
    b r17_333b218
check:
    ldr w9,[x8,#4]
    cbnz w9,driver_abort
    addr x8,0x025f4a8c
    ldr w9,[x8]
    cbnz w9,occupied
    addr x8,0x05e8a788
    ldr x9,[x8]
    cbnz x9,occupied
    stp x2,x3,[sp,#-32]!
    str x30,[sp,#16]
    bl phy_clear
    cbnz w0,clear_error
    ldp x2,x3,[sp]
    mov x0,#0
    mov x1,#0
    bl r17_333b218
    ldr x30,[sp,#16]
    add sp,sp,#32
    addr x8,0x025f4a8c
    ldr w9,[x8]
    cbz w9,refused
    phase x8
    str w9,[x8,#16]
    cbz w0,return
    mov w9,#2
    str w9,[x8,#4]
    b detach_abort
clear_error:
    add sp,sp,#32
    mov w9,#9
    b refuse
occupied:
    mov w9,#8
    b refuse
refused:
    // The native helper may publish its callback before the IRQ service
    // rejects registration. Mask that producer on this path too.
    mov w9,#2
    phase x8
    str w9,[x8,#4]
    b detach_abort
refuse:
    phase x8
    str w9,[x8,#4]
    b driver_abort

// BL at 034b68d0. Reproduce 0333bb00 up to the native status read,
// with a finite poll budget only on the protected path.
ready:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.eq polling
    b r17_333bb00
polling:
    stp x19,x30,[sp,#-32]!
    add x0,sp,#24
    bl r17_145a07c
    str wzr,[sp,#28]
    add x0,sp,#24
    bl r17_145a00c
    cbnz w0,poll_failed
    mov w19,#POLL_LIMIT
poll:
    add x0,sp,#24
    bl r17_145a07c
    ldr w0,[sp,#28]
    cmp w0,#1
    b.eq ready_done
    subs w19,w19,#1
    b.ne poll
poll_failed:
    ldp x19,x30,[sp],#32
    // Pair the enable at 034b6850, following the native 034b68e0.
    mov w0,#0
    mov w1,#0
    mov w2,#0
    bl r17_333a9e0
    // The caller took lock 0x22 at 034b6804. Release it exactly once.
    mov w0,#0x22
    bl r17_162d2d8
    mov w9,#3
    phase x8
    str w9,[x8,#4]
    b detach_abort
ready_done:
    ldp x19,x30,[sp],#32
    mov w0,#0
    ret

wait:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne wait_stock
    b phy_wait
wait_stock:
    b r17_162d3a8

// The wait failed. Cancel its optional diagnostic and skip the success
// path at 034b694c. Do not fabricate either of the missing event bits.
expired:
    phase x8
    str w0,[x8,#12]
    mov w9,#4
    str w9,[x8,#4]
    bl r17_34cdf34
detach_abort:
    bl release_irq
driver_abort:
    mov w0,#0x81
    b r17_34b6a14

// The original unsubscribe loses the status of 0162b7bc and clears its
// callback even on error. Leave a valid callback pinned on a failed release.
unregister:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.eq checked_release
    b r17_333b218
checked_release:
    stp x29,x30,[sp,#-16]!
    bl release_irq
    ldp x29,x30,[sp],#16
    phase x8
    ldr w9,[x8,#8]
    cbz w9,return
    mov w9,#5
    str w9,[x8,#4]
    b driver_abort
release_irq:
    stp x19,x30,[sp,#-48]!
    phase x19
    addr x8,0x05e8a788
    ldr x8,[x8]
    addr x9,0x034aef24
    cmp x8,x9
    b.ne irq_error
    addr x8,0x025f4a8c
    ldr w8,[x8]
    ldr w9,[x19,#16]
    cmp w8,w9
    b.ne irq_error
    stp xzr,xzr,[sp,#16]
    str xzr,[sp,#32]
    mov w0,#0
    mov w1,#0
    add x2,sp,#16
    bl r17_145c2b8
    cbnz w0,irq_error
    ldr w8,[x19,#16]
    cbz w8,unregistered
    mov w0,#0x2d
    bl r17_162b7bc
    cbnz w0,irq_error
unregistered:
    addr x8,0x05e8a788
    str xzr,[x8]
    str wzr,[x19,#16]
    bl phy_clear
    cbz w0,irq_done
irq_error:
    mov w8,#1
    str w8,[x19,#8]
irq_done:
    mov w0,#0
    ldp x19,x30,[sp],#48
    ret

// Skip the post-switch operations on an aborted timing request.
driver_result:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne driver_normal
    ldr w9,[x8,#4]
    cbnz w9,driver_leave
driver_normal:
    mov w19,w0
    b r17_34ca0c0
driver_leave:
    b r17_34ca0d0


// Isolated worker only. Other tasks and power-off events are unmodeled.
// Keep native cleanup on every entered read, write and batch request.
// A pending request is quarantined. No new command can supersede it.
.macro entry label, value, denied, next
\label:
    cbnz \value,1f
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne 2f
    ldr w9,[x8,#4]
    cbnz w9,3f
    str wzr,[x8,#120]
2:
    jump \next
1:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne 3f
    mov w9,#6
    str w9,[x8,#4]
3:
    jump \denied
.endm
entry submit_write,w0,0x03338e1c,0x03338d50
entry submit_read,w0,0x03338f60,0x03338e54
entry submit_batch,w25,0x03339160,0x03339068

.macro poll label, flag, result, loop, denied, next
\label:
    cbz \flag,3f
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne 1f
    ldr w9,[x8,#120]
    add w9,w9,#1
    str w9,[x8,#120]
    cmp w9,#BUS_LIMIT
    b.lo 1f
    addr x10,0x05c1bc18
    ldr w10,[x10]
    str w10,[x8,#240]
    mov w9,#6
    str w9,[x8,#4]
    mov \result,#0x81
    jump \denied
1:
    jump \loop
3:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne 4f
    str wzr,[x8,#120]
4:
    jump \next
.endm
poll poll_write,w19,w19,0x03338ddc,0x03338dec,0x03338dec
poll poll_read,w20,w20,0x03338ef8,0x03338f60,0x03338f0c
poll poll_batch,w0,w25,0x033390d0,0x0333913c,0x033390e4

compare:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne normal_check
    ldr w9,[x8,#4]
    cbnz w9,leave_setup
    cmp w22,w0
    b.eq normal_check
    ldr w9,[x8,#116]
    add w9,w9,#1
    str w9,[x8,#116]
    cmp w9,#2
    b.lo normal_check
    mov w9,#7
    str w9,[x8,#4]
leave_setup:
    mov w0,#0x81
    b r17_34c41d4
normal_check:
    cmp w22,w0
    b r17_34c4130

command_result:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne normal_setup
    ldr w9,[x8,#4]
    cbz w9,normal_setup
    cmp w9,#6
    b.eq drain
command_failed:
    mov w0,#0x81
    b r17_34ca0d0
normal_setup:
    mov w0,w21
    b r17_34ca0b8

// Command cleanup normally writes zero to 0xff948200. We cannot infer
// completion from that write while a physical request is still outstanding.
finish_command:
    phase x8
    ldr w9,[x8]
    cmp w9,#1
    b.ne normal_finish
    ldr w9,[x8,#4]
    cmp w9,#6
    b.ne normal_finish
    mov w0,#0x81
    ret
normal_finish:
native_finish:
    stp x29,x30,[sp,#-48]!
    b r17_333916c


// A late command may complete while error handling is in flight. Require the
// original token before and after polling. No abort writes or assumed reset.
// For the isolated CPU worker only. Counts are fixture budgets, not time.
drain:
    ldr w9,[x8,#24]
    cbnz w9,command_failed
    ldr w9,[x8,#240]
    cbz w9,command_failed
    stp x19,x30,[sp,#-48]!
    stp x20,x21,[sp,#16]
    mov x19,x8
    mov w20,#4096
    mov w21,#0
drain_poll:
    addr x8,0x05c1bc18
    ldr w8,[x8]
    ldr w9,[x19,#240]
    cmp w8,w9
    b.ne drain_done
    add x0,sp,#32
    // The getter also leaves the busy bit in w0. Its output is the stack word.
    bl r17_1445d98
    ldr w8,[sp,#32]
    cmp w8,#0
    csinc w21,wzr,w21,ne
    str w21,[x19,#244]
    cmp w21,#10
    b.eq drain_release
    subs w20,w20,#1
    b.ne drain_poll
    b drain_done
drain_release:
    addr x8,0x05c1bc18
    ldr w8,[x8]
    ldr w9,[x19,#240]
    cmp w8,w9
    b.ne drain_done
    // Re-enter the original finalizer at its intact second instruction.
    bl native_finish
    cbnz w0,drain_done
    addr x8,0x05c1bc18
    ldr w8,[x8]
    cbnz w8,drain_done
    mov w9,#8
    str w9,[x19,#4]
drain_done:
    ldp x20,x21,[sp,#16]
    ldp x19,x30,[sp],#48
    b command_failed

// S II 1.20 offline fixture only. BL from 034b6944 with w0=mask,
// x1=sp+0x2c, w2=-1, w3=1. Keep the original success continuation.
.section .text.entry,"ax"
.p2align 2
.macro target addr
    movz x16, #(\addr & 65535)
    movk x16, #(\addr >> 16), lsl #16
.endm
phy_wait:
    cmp w0, #0x30
    b.ne stock
    stp x19, x30, [sp, #-16]!
    mov x19, x1
    target 0x585bc
    blr x16
    cmp w0, #0x6d
    mov w0, #0x30
    mov x1, x19
    mov w3, #1
    b.ne other_task
    mov w2, #TIMEOUT
    target 0x0162d3a8
    blr x16
    cbz w0, done
    // The S II wait wrapper copies the result even on -50. Invalidate
    // that word, retain the failure, and drain only the two PHY bits.
    str wzr, [x19]
    mov w19, w0
    bl phy_clear
    mov w0, w19
    ldp x19, x30, [sp], #16
    b expired
done:
    ldp x19, x30, [sp], #16
    ret
other_task:
    ldp x19, x30, [sp], #16
    mov w2, #-1
stock:
    target 0x0162d3a8
    br x16
// Also call before registration and after producer shutdown. A late
// signal remains possible while a callback is outstanding.
phy_clear:
    mov w0, #0x6d
    mov x1, #-49
    target 0x4b67c
    br x16

// This tests serialized callback entry and notice dispatch. A delayed old
// IRQ executing with a new token is indistinguishable at this boundary.
on_frame:
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.ne frame_native
    addr x10,0x0605c5cc
    ldp w11,w12,[x10]
    cbz w11,frame_native
    cbz w12,frame_native
    cmp w11,w12
    b.eq frame_native
    ldr w9,[x8,#24]
    cmp w9,#99
    b.eq frame_new
    stp w11,w12,[x8,#144]
    ldr w9,[x8,#260]
    add w9,w9,#1
    str w9,[x8,#260]
    b frame_native
frame_new:
    cmp w9,#99
    b.ne frame_native
    addr x10,0x061ec420
    ldr w9,[x10]
    cmp w9,#3
    b.ne frame_native
    ldp w9,w10,[x8,#144]
    cbz w9,frame_native
    cbz w10,frame_native
    cmp w11,w9
    ccmp w11,w10,#4,ne
    ccmp w12,w9,#4,ne
    ccmp w12,w10,#4,ne
    b.eq frame_native
    ldr w9,[x8,#152]
    cbnz w9,frame_again
    stp w11,w12,[x8,#152]
frame_again:
    ldp w9,w10,[x8,#152]
    cmp w11,w9
    ccmp w12,w10,#0,eq
    b.ne frame_native
    ldr w9,[x8,#160]
    cmp w9,#2
    b.hs frame_native
    add w9,w9,#1
    str w9,[x8,#160]
frame_native:
    stp x29,x30,[sp,#-32]!
    b r17_34894dc

on_dispatch:
    cbz x0,no_table
    cmp w1,#13
    b.ne dispatch_native
    mov w9,#0x1590
    cmp w2,w9
    b.ne dispatch_native
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.ne dispatch_native
    ldr w9,[x8,#24]
    cmp w9,#99
    b.ne dispatch_native
    addr x9,0x061ec420
    ldr w9,[x9]
    cmp w9,#3
    b.ne dispatch_native
    addr x9,0x0605c5cc
    ldp w10,w11,[x9]
    ldp w12,w13,[x8,#152]
    cmp w10,w12
    ccmp w11,w13,#0,eq
    b.ne reject
    ldp w10,w11,[x8,#160]
    cmp w11,w10
    b.hs reject
    add w11,w11,#1
    str w11,[x8,#164]
    cmp w11,#2
    b.ne dispatch_native
    str wzr,[x8,#24]
    mov w9,#4
    stlr w9,[x8]
dispatch_native:
    b r17_3469a18
reject:
    ldr w10,[x8,#168]
    add w10,w10,#1
    str w10,[x8,#168]
no_table:
    b r17_3469a68

// Emulator only. Retain the two original frame owners and timer identity.
first_owner:
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.ne unwind
    ldr w9,[x8,#24]
    cbnz w9,unwind
    addr x9,0x0605c5d0
    ldr w10,[x9]
    str w10,[x8,#176]
    addr x9,0x0621eabc
    ldr w10,[x9]
    str w10,[x8,#184]
    b unwind
second_owner:
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.ne unwind
    ldr w9,[x8,#24]
    cbnz w9,unwind
    addr x9,0x0605c5cc
    ldr w10,[x9]
    str w10,[x8,#180]
unwind:
    ldp x29,x30,[sp],#16
    ret

.macro exact key, n
    addr x9, \key
    ldr w9,[x9]
    cmp w9,#\n
    b.ne pass
.endm

deadline:
    mov w8,#0x15d2
    cmp w0,w8
    b.ne pass
    phase x8
    ldr w9,[x8]
    cmp w9,#2
    b.ne pass
    ldr w9,[x8,#24]
    cbnz w9,pass
    exact 0x06197d00,13
    exact 0x061ec420,3
    exact 0x05ffe278,1
    exact 0x061e2e30,325
    ldr w10,[x8,#308]
    sub w10,w10,#76
    addr x9,0x061e2f58
    ldr w9,[x9]
    cmp w9,w10
    b.ne pass
    exact 0x027d92b4,325
    addr x9,0x027d92bc
    ldr w9,[x9]
    cmp w9,w10
    b.ne pass
    exact 0x027d92ec,30
    exact 0x025f4a8c,0
    exact 0x05e8a788,0
    exact 0x05e8a78c,0
    exact 0x0621eac0,0
    exact 0x0621eac4,0
    stp x19,x30,[sp,#-16]!
    mov x19,x8
    mov w9,#1
    str w9,[x19,#172]
    ldp w9,w10,[x19,#176]
    cbz w9,fail
    cbz w10,fail
    cmp w9,w10
    b.eq fail
    addr x11,0x0605c5cc
    ldp w12,w13,[x11]
    cmp w12,w10
    ccmp w13,w9,#0,eq
    b.ne fail
    ldr w0,[x19,#184]
    cbz w0,fail
    addr x8,0x0621eabc
    ldr w9,[x8]
    cmp w9,w0
    b.ne fail
    mov w9,#2
    str w9,[x19,#172]
    bl r17_162ece8
    cbnz w0,fail
    addr x8,0x0621eabc
    ldr w9,[x8]
    ldr w10,[x19,#184]
    cmp w9,w10
    b.ne fail
    str wzr,[x8]
    mov w9,#3
    str w9,[x19,#172]
    bl r17_3485558
    bl r17_348558c
    addr x9,0x0605c5cc
    ldp w10,w11,[x9]
    orr w10,w10,w11
    cbnz w10,fail
    mov w9,#4
    str w9,[x19,#172]
    str w9,[x19,#24]
    mov w9,#10
    str w9,[x19,#256]
    str wzr,[x19,#116]
    mov w9,#1
    str w9,[x19]
    add x0,x19,#352
    ldr w9,[x0,#36]
    cmp w9,#325
    b.ne fail
    mov x1,#0
    mov x2,#0
    mov x3,#1
    bl r17_34c9fec
    cbnz w0,fail
    ldp w9,w10,[x19,#4]
    orr w9,w9,w10
    cbnz w9,fail
    mov w9,#5
    str w9,[x19,#172]
    bl r17_3485424
    bl r17_3485450
    addr x9,0x0605c5cc
    ldp w10,w11,[x9]
    cbz w10,fail
    cbz w11,fail
    cmp w10,w11
    b.eq fail
    ldp w12,w13,[x19,#176]
    cmp w10,w12
    ccmp w10,w13,#4,ne
    ccmp w11,w12,#4,ne
    ccmp w11,w13,#4,ne
    b.eq fail
    mov w9,#2
    str w9,[x19]
    mov w9,#6
    str w9,[x19,#172]
    b deadline_done
fail:
    mov w9,#3
    str w9,[x19]
deadline_done:
    mov w0,#0
    ldp x19,x30,[sp],#16
    ret
pass:
    b r17_3482638

// C325 has its own rate code and uses the R14 bank and gain family.
.macro when325 native
    cmp w0,#325
    b.ne \native
    phase x8
    ldr w8,[x8,#296]
    cbz w8,\native
.endm
gain_slot:
    when325 original_gain
    mov w0,#14
    ret
original_gain:
    ubfiz x2,x0,#3,#32
    b native_gain
.macro key label,value
\label:
    when325 stock_key
    addr x0,\value
    add x30,x30,#12
    ret
.endm
key aux0,0x14881
key aux1,0x1711
key aux2,0x17934
stock_key:
    b native_keys

// No logging calls, stack operations in the stock
// selection observation. Preserve NZCV and all source registers.
selected:
    mov w23,w0
    phase x16
    ldr w17,[x16,#32]
    cbz w17,1f
    str w0,[x16,#268]
    str w20,[x16,#272]
1:  b resume_pick
copied:
    phase x16
    ldr w17,[x16]
    sub w17,w17,#1
    cbnz w17,1f
    ldr w17,[x16,#24]
    cbnz w17,2f
    str w2,[x16,#276]
    b 1f
2:  str w2,[x16,#280]
1:  addr x0,0x061b9000
    b resume_copy
.text
gains:
    ldrh w1,[sp,#0x8e]
    phase x16
    ldr w17,[x16]
    sub w17,w17,#1
    cbnz w17,1f
    ldr w17,[x16,#24]
    cbnz w17,1f
    str w24,[x16,#284]
    str w1,[x16,#288]
1:  b next_gains
.section .text.display,"ax"
stamp:
menu:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    bl draw
    stp x0,x1,[sp,#-16]!
    bl warning
    cbz w0,1f
    addr x0,0x1e02f20
    bl draw
    nop
    nop
1:
    ldp x0,x1,[sp],#16
    ldp x29,x30,[sp],#16
    ret

// During one protected retry keep the last completed standby history.
// The native driver otherwise sees 325 -> 325 and omits transition writes.
.text
history:
    sub w16,w20,#325
    cbnz w16,1f
    sub w16,w1,#325
    cbnz w16,1f
    ldr w16,[x0,#12]
    sub w16,w16,#377
    cbnz w16,1f
    phase x16
    ldr w17,[x16]
    sub w17,w17,#1
    cbnz w17,1f
    ldr w17,[x16,#24]
    cbnz w17,2f
1:  str w1,[x0,#12]
2:  b native_history

// Derive the movie choice at the reader. Preserve the original two-way table,
// both branches' flags and every unselected lookup.
.section .text.display,"ax"
.macro movie_pick name,index,result,base,retpc
\name:
    ldr \result,[\base,\index,lsl #2]
    sub x16,\index,#88
    lsr x16,x16,#1
    cbnz x16,1f
    phase x16
    ldr w16,[x16,#296]
    cbz w16,1f
    mov \result,#325
1:  b \retpc
.endm
// First two sites overwrite x0. Third site retains the index in x0.
movie_pick primary,x19,w0,x0,after_primary
movie_pick secondary,x19,w0,x0,after_secondary
movie_pick query,x0,w27,x1,after_query

.section .text.entry,"ax"
geometry:
    sub w0,w0,#1
    sub w16,w0,#324
    cbnz w16,1f
    phase x16
    ldr w16,[x16,#296]
    cbz w16,1f
    mov w0,#319
1:  b native_geometry

// GFX100S II 1.20. All original arguments and return values stay with stock.
// Flight recorder. The only writes outside its private memory are the original
// RAM publication below and the native file and display service calls.
.section .text.entry,"ax"
.global media_publish
media_publish:
    // 0x011eae50 inside the native drive-state publication lock.
    str w21,[x2,w20,sxtw #2]
    cbnz w20,1f
    adrp x16,requested
    add x16,x16,:lo12:requested
    ldar w17,[x16]
    cbz w17,1f
    adrp x16,mount_epoch
    add x16,x16,:lo12:mount_epoch
    ldr w17,[x16]
    add w17,w17,#1
    stlr w17,[x16]
1:  b next_media

// First recorder format selection inside 03154c78. Use the original arguments
// for every ordinary clip and all other instances of the format routine.
.section .recorder,"ax"
.global issue, cache_first, cache_second, copy_frame, bank_rate, sw_end
issue:
    stp x29,x30,[sp,#-96]!
    mov x29,sp
    stp x0,x1,[sp,#16]
    stp x2,x3,[sp,#32]
    stp x4,x5,[sp,#48]
    stp x6,x7,[sp,#64]
    bl admit
    str w0,[sp,#80]
    ldp x0,x1,[sp,#16]
    ldp x2,x3,[sp,#32]
    ldp x4,x5,[sp,#48]
    ldp x6,x7,[sp,#64]
    ldr w8,[sp,#80]
    cbz w8,plain
    mov w4,#5
    mov w5,#5
    bl format_lookup
    phase x8
    str w0,[x8,#320]
    sub w10,w0,#35
    cmp w10,#4
    b.ls activate
    // If there is no supported result, re-run the original query.
    ldp x0,x1,[sp,#16]
    ldp x2,x3,[sp,#32]
    ldp x4,x5,[sp,#48]
    ldp x6,x7,[sp,#64]
    mov w9,#83
    str w9,[x8,#264]
    b plain
activate:
    mov w9,#1
    str w9,[x8,#32]
    add x8,x8,#296
    stlr w9,[x8]
    ldp x29,x30,[sp],#96
    ret
plain:
    ldp x29,x30,[sp],#96
    b format_lookup

// All callers of these two 1.20 accessors are movie worker capacity,
// timing and duration decisions. No store to either packed settings cache.
.macro as50
    sub w9,w0,#3
    cbnz w9,1f
    phase x8
    add x8,x8,#296
    ldar w9,[x8]
    cbz w9,1f
    mov w0,#5
1:  ret
.endm
cache_first:
    ldr w0,[x0,#0x940]
    as50
cache_second:
    ldr w0,[x0,#0x944]
    as50

// Only task 38's recorder frame copy, never the other two clients.
copy_frame:
    stp x0,x30,[sp,#-16]!
    bl native_frame
    ldp x8,x30,[sp],#16
    phase x9
    add x9,x9,#296
    ldar w10,[x9]
    cbz w10,1f
    add x8,x8,#3,lsl #12
    add x8,x8,#0xff0
    ldp w10,w11,[x8]
    cmp w10,#3
    ccmp w11,#3,#0,eq
    b.ne 1f
    mov w10,#5
    stp w10,w10,[x8]
    ldr w10,[x9,#28]
    add w10,w10,#1
    str w10,[x9,#28]
1:  ret

// The stock 25p bank remains unchanged. Expose index 4 only for the
// active bank during the camera's native recording switch.
bank_rate:
    ldr w9,[x0,#40]
    sub w10,w9,#2
    cbnz w10,2f
    addr x10,0x02469588
    sub x10,x10,x0
    cbz x10,3f
    // The camera double-buffers its profile at stride 0x2e20.
    addr x10,0x0246c3a8
    sub x10,x10,x0
    cbnz x10,2f
3:  phase x10
    add x10,x10,#296
    ldar w11,[x10]
    cbz w11,2f
    addr x11,0x05ffe278
    ldr w11,[x11]
    sub w11,w11,#1
    cbnz w11,2f
    // Keep the last resolved bank for the log, 1 or 2.
    addr x11,0x02469588
    sub x11,x0,x11
    lsr x11,x11,#13
    add w11,w11,#1
    str w11,[x10,#36]
    mov w9,#4
2:  mov w0,w9
    ret

// The only native switch-off caller. Return to unmodified bank inputs
// before the standby descriptor is requested. Do not invent callbacks.
sw_end:
    phase x8
    add x8,x8,#296
    ldar w9,[x8]
    cbz w9,1f
    str w9,[x8,#32]
    sub x9,x8,#264
    str wzr,[x9]
    stlr wzr,[x8]
1:  b native_switch

// One display-only list builder call. W20, W21 belong to the stock caller.
// Tail-call picker with the original result, menu and column.
.section .journal,"ax"
.global list_rate, apply_rate
list_rate:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    bl read_item
    mov w1,w20
    mov w2,w21
    ldp x29,x30,[sp],#16
    b picker

// Only the movie edit worker. Translate the UI index here, ahead of the
// stock profile transaction. X0 remains the key. No writes to saved settings.
apply_rate:
    stp x0,x30,[sp,#-16]!
    bl edit
    mov w1,w0
    ldp x0,x30,[sp],#16
    b apply_item

// Observe the completed native command, before the UI chooses a synchronous
// or deferred close. Preserve native return values and never synthesize a key.
.global nav
nav:
    stp x0,x1,[sp,#-48]!
    stp x2,x30,[sp,#16]
    bl navigate
    stp x0,x1,[sp,#32]
    mov w3,w0
    ldp x0,x1,[sp]
    ldr x2,[sp,#16]
    bl finish_edit
    ldp x0,x1,[sp,#32]
    ldr x30,[sp,#24]
    add sp,sp,#48
    ret

// Task 38 has latched the 50p format. The measured receiver's native
// type-3 timing fits one 20 ms frame from Tv 5.65 onward. Keep the
// settings and metering source untouched. W2 is in hundredths of a stop.
// The 1.20 movie group builder expands the value for both driver copies.
.section .recorder,"ax"
.global shutter
shutter:
    sub w9,w23,#325
    cbnz w9,1f
    phase x8
    add x8,x8,#296
    ldar w9,[x8]
    cbz w9,1f
    addr x9,0x05ffe278
    ldr w9,[x9]
    sub w9,w9,#1
    cbnz w9,1f
    mov w9,#565
    cmp w2,w9
    csel w2,w9,w2,lo
1:  b movie_exposure

// Movie Mode's display cache is separate from the live picker. Only
// project the backing rate when drawing the rate detail of the size row.
// Everywhere else (including profile calculations) receives the native get.
.section .journal,"ax"
.global show_rate, shade_rate
show_rate:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    bl read_item
    mov x1,x19
    mov x2,x20
    mov w3,w21
    ldp x29,x30,[sp],#16
    b display_value

shade_rate:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    bl native_status
    mov x1,x27
    mov x2,x19
    mov x3,x20
    // 02d59a9c saves its caller's return address at SP + 8.
    // Our frame is still on the stack, so use 16 + 8 here.
    ldr x4,[sp,#24]
    ldp x29,x30,[sp],#16
    b display_status

// Native 1.20 drawing code asks about each possible frame rate. Change
// only the temporary answer in the six drawing groups, never the display
// cache, playback, recorder input, metering or preview timing.
.section .journal,"ax"
.global hud_rate, badge
hud_rate:
    ldr w2,[x1,#0x668]
    cmp w2,#3
    b.ne 2f
    cmp w0,#2500
    b.eq 1f
    mov w1,#5000
    cmp w0,w1
    b.ne 2f
1:  stp x0,x30,[sp,#-144]!
    stp x3,x4,[sp,#16]
    stp x5,x6,[sp,#32]
    stp x7,x8,[sp,#48]
    stp x9,x10,[sp,#64]
    stp x11,x12,[sp,#80]
    stp x13,x14,[sp,#96]
    stp x15,x16,[sp,#112]
    stp x17,x18,[sp,#128]
    mov x0,x30
    bl draw50
    cmp w0,#0
    mov w2,#3
    mov w1,#5
    csel w2,w1,w2,ne
    ldp x3,x4,[sp,#16]
    ldp x5,x6,[sp,#32]
    ldp x7,x8,[sp,#48]
    ldp x9,x10,[sp,#64]
    ldp x11,x12,[sp,#80]
    ldp x13,x14,[sp,#96]
    ldp x15,x16,[sp,#112]
    ldp x17,x18,[sp,#128]
    ldp x0,x30,[sp],#144
2:  b resume_hud

// The movie settings resource lookup expects a zero-based rate index.
badge:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    bl native_badge
    cmp w0,#2
    b.ne 1f
    bl project50
    add w0,w0,#1
    lsl w0,w0,#1
1:  ldp x29,x30,[sp],#16
    ret
