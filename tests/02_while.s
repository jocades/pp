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
LOP_0: ; Op{code = "INT", operand = 0}
  mov x8, #0
  str x8, [x28], #8
LOP_1: ; Op{code = "DUP", operand = 0}
  ldr x8, [x28, #-8]
  str x8, [x28], #8
LOP_2: ; Op{code = "INT", operand = 5}
  mov x8, #5
  str x8, [x28], #8
LOP_3: ; Op{code = "LT", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  cmp x8, x9
  cset x8, lt
  str x8, [x28, #-8]
LOP_4: ; Op{code = "JUMPZ", operand = 10}
  ldr x8, [x28, #-8]!
  cbz x8, LOP_10
LOP_5: ; Op{code = "DUP", operand = 0}
  ldr x8, [x28, #-8]
  str x8, [x28], #8
LOP_6: ; Op{code = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_7: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_8: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_9: ; Op{code = "JUMP", operand = 1}
  b LOP_1
LOP_10: ; Op{code = "DROP", operand = 0}
  sub x28, x28, #8
LOP_11:
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
