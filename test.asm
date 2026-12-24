.bss
.align 4
stack: .skip 65536
.text
.global _main
.align 2
_main:
  adrp x28, stack@PAGE
  add  x28, x28, stack@PAGEOFF
  stp x29, x30, [sp, #-16]!
  mov x29, sp
LOP_0: ; Op{kind = "INT", operand = 34}
  mov x0, #34
  str x0, [x28], #8
LOP_1: ; Op{kind = "INT", operand = 35}
  mov x0, #35
  str x0, [x28], #8
LOP_2: ; Op{kind = "ADD", operand = 0}
  ldr x1, [x28, #-8]!
  ldr x0, [x28, #-8]
  add x0, x0, x1
  str x0, [x28, #-8]
LOP_3: ; Op{kind = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
