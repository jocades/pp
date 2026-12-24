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
  mov x8, #34
  str x8, [x28], #8
LOP_1: ; Op{kind = "INT", operand = 35}
  mov x8, #35
  str x8, [x28], #8
LOP_2: ; Op{kind = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_3: ; Op{kind = "INT", operand = 69}
  mov x8, #69
  str x8, [x28], #8
LOP_4: ; Op{kind = "EQ", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  cmp x8, x9
  cset x8, eq
  str x8, [x28, #-8]
LOP_5: ; Op{kind = "IF", operand = 8}
  ldr x8, [x28, #-8]!
  cbz x8, LOP_8
LOP_6: ; Op{kind = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_7: ; Op{kind = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_8: ; Op{kind = "END", operand = 0}
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
