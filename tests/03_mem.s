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
LOP_0: ; Op{code = "INT", operand = 111}
  mov x8, #111
  str x8, [x28], #8
LOP_1: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_2: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_3: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_4: ; Op{code = "LOAD8", operand = 0}
  ldr x8, [x28, #-8]
  ldrb w8, [x8]
  str x8, [x28, #-8]
LOP_5: ; Op{code = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_6: ; Op{code = "INT", operand = 222}
  mov x8, #222
  str x8, [x28], #8
LOP_7: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_8: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_9: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_10: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_11: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_12: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_13: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_14: ; Op{code = "LOAD8", operand = 0}
  ldr x8, [x28, #-8]
  ldrb w8, [x8]
  str x8, [x28, #-8]
LOP_15: ; Op{code = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_16: ; Op{code = "INT", operand = 333}
  mov x8, #333
  str x8, [x28], #8
LOP_17: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_18: ; Op{code = "INT", operand = 2}
  mov x8, #2
  str x8, [x28], #8
LOP_19: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_20: ; Op{code = "STORE64", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  str x9, [x8]
LOP_21: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_22: ; Op{code = "INT", operand = 2}
  mov x8, #2
  str x8, [x28], #8
LOP_23: ; Op{code = "ADD", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  add x8, x8, x9
  str x8, [x28, #-8]
LOP_24: ; Op{code = "LOAD64", operand = 0}
  ldr x8, [x28, #-8]
  ldr x8, [x8]
  str x8, [x28, #-8]
LOP_25: ; Op{code = "DUMP", operand = 0}
  ldr x0, [x28, #-8]!
  bl _dump
LOP_26:
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
