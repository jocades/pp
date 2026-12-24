.bss
.align 4
stack: .skip 65536

.text
.global _main
.align 2
_main:
  adrp x28, stack@PAGE
  add  x28, x28, stack@PAGEOFF

  // save frame pointer & link register
  stp x29, x30, [sp, #-16]!
  mov x29, sp

  ; push(2)
  mov x8, #2
  str x8, [x28], #8

  ; push(3)
  mov x8, #3
  str x8, [x28], #8

  ; add()
  ; ldr x9, [x28, #-8]!
  ; ldr x8, [x28, #-8]!
  ; add x8, x8, x9
  ; str x8, [x28], #8

  ; a b -- (a+b)
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]

  ldr x0, [x28, #-8]!
  bl _dump

  // restore x29/x30 and return cleanly from _main (or exit via syscall)
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret

  ; ldr x0, [x28, #-8]
  ; ret
  ; ldr x0, [x28, #-8]
  ; mov x16, #1
  ; svc #0x80
