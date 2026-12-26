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
LOP_0: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_1: ; Op{code = "INT", operand = 72}
  mov x8, #72
  str x8, [x28], #8
LOP_2: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_3: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_4: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_5: ; Op{code = "INT", operand = 101}
  mov x8, #101
  str x8, [x28], #8
LOP_6: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_7: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_8: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_9: ; Op{code = "INT", operand = 108}
  mov x8, #108
  str x8, [x28], #8
LOP_10: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_11: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_12: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_13: ; Op{code = "INT", operand = 108}
  mov x8, #108
  str x8, [x28], #8
LOP_14: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_15: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_16: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_17: ; Op{code = "INT", operand = 111}
  mov x8, #111
  str x8, [x28], #8
LOP_18: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_19: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_20: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_21: ; Op{code = "INT", operand = 32}
  mov x8, #32
  str x8, [x28], #8
LOP_22: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_23: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_24: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_25: ; Op{code = "INT", operand = 87}
  mov x8, #87
  str x8, [x28], #8
LOP_26: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_27: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_28: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_29: ; Op{code = "INT", operand = 111}
  mov x8, #111
  str x8, [x28], #8
LOP_30: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_31: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_32: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_33: ; Op{code = "INT", operand = 114}
  mov x8, #114
  str x8, [x28], #8
LOP_34: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_35: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_36: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_37: ; Op{code = "INT", operand = 108}
  mov x8, #108
  str x8, [x28], #8
LOP_38: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_39: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_40: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_41: ; Op{code = "INT", operand = 100}
  mov x8, #100
  str x8, [x28], #8
LOP_42: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_43: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_44: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_45: ; Op{code = "INT", operand = 33}
  mov x8, #33
  str x8, [x28], #8
LOP_46: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_47: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_48: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_49: ; Op{code = "INT", operand = 10}
  mov x8, #10
  str x8, [x28], #8
LOP_50: ; Op{code = "OVER", operand = 0}
  ldr x8, [x28, #-16]
  str x8, [x28], #8
LOP_51: ; Op{code = "STORE8", operand = 0}
  ldr x8, [x28, #-8]!
  ldr x9, [x28, #-8]!
  strb w9, [x8]
LOP_52: ; Op{code = "INC", operand = 0}
  ldr x8, [x28, #-8]
  add x8, x8, #1
  str x8, [x28, #-8]
LOP_53: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_54: ; Op{code = "SUB", operand = 0}
  ldr x9, [x28, #-8]!
  ldr x8, [x28, #-8]
  sub x8, x8, x9
  str x8, [x28, #-8]
LOP_55: ; Op{code = "MEM", operand = 0}
  adrp x8, memory@PAGE
  add  x8, x8, memory@PAGEOFF
  str  x8, [x28], #8
LOP_56: ; Op{code = "INT", operand = 1}
  mov x8, #1
  str x8, [x28], #8
LOP_57: ; Op{code = "INT", operand = 4}
  mov x8, #4
  str x8, [x28], #8
LOP_58: ; Op{code = "SYSCALL3", operand = 0}
  ldr x16, [x28, #-8]!
  ldr x0, [x28, #-8]!
  ldr x1, [x28, #-8]!
  ldr x2, [x28, #-8]!
  svc #0x80
  str x0, [x28], #8
LOP_59: ; Op{code = "DROP", operand = 0}
  sub x28, x28, #8
LOP_60:
  ldp x29, x30, [sp], #16
  mov x0, #0
  ret
