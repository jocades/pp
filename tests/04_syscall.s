.bss
.align 4
stack: .skip 65536
memory: .skip 1048576

.text
.global _main
.align 2
_main:
  adrp x28, stack@PAGE
  add  x28, x28, stack@PAGEOFF
  stp x29, x30, [sp, #-16]!
  mov x29, sp
LOP_0: ; Op{code = "INT", operand = 104}
  mov x8, #104
  str x8, [x28], #8
LOP_1: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_2: ; Op{code = "INT", operand = 0}
  mov x8, #0
  str x8, [x28], #8
LOP_3: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_4: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_5: ; Op{code = "INT", operand = 105}
  mov x8, #105
  str x8, [x28], #8
LOP_6: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_7: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_8: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_9: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_10: ; Op{code = "INT", operand = 10}
  mov x8, #10
  str x8, [x28], #8
LOP_11: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_12: ; Op{code = "INT", operand = 2}
  mov x8, #2
  str x8, [x28], #8
LOP_13: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_14: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_15: ; Op{code = "INT", operand = 0}
  mov x8, #0
  str x8, [x28], #8
LOP_16: ; Op{code = "DUP", operand = 0}
  ldr x8, [x28, #-8]
  str x8, [x28], #8
LOP_17: ; Op{code = "INT", operand = 3}
  mov x8, #3
  str x8, [x28], #8
LOP_18: ; Op{code = "LT", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  cmp x8, x9
  cset x8, lt
  str x8, [x28, #-8]
LOP_19: ; Op{code = "JUMPZ", operand = 27}
  ldr x8, [x28, #-8]!
  cbz x8, LOP_27
LOP_20: ; Op{code = "DUP", operand = 0}
  ldr x8, [x28, #-8]
  str x8, [x28], #8
LOP_21: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_22: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_23: ; Op{code = "LOAD8", operand = 0}
  ldr x8, [x28, #-8]
  ldrb w8, [x8]
  str x8, [x28, #-8]
LOP_24: ; Op{code = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_25: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_26: ; Op{code = "JUMP", operand = 16}
  b LOP_16
LOP_27: ; Op{code = "DROP", operand = 0}
  sub x28, x28, #8
LOP_28: ; Op{code = "INT", operand = 3}
  mov x8, #3
  str x8, [x28], #8
LOP_29: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_30: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_31: ; Op{code = "INT", operand = 4}
  mov x8, #4
  str x8, [x28], #8
LOP_32: ; Op{code = "SYSCALL3", operand = 0}
  ldr x16, [x28, #-8]!
  ldr x0, [x28, #-8]!
  ldr x1, [x28, #-8]!
  ldr x2, [x28, #-8]!
  svc #0x80
  str x0, [x28], #8
LOP_33:
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
