mem
  72  over !8 inc
  101 over !8 inc
  108 over !8 inc
  108 over !8 inc
  111 over !8 inc
  32  over !8 inc
  87  over !8 inc
  111 over !8 inc
  114 over !8 inc
  108 over !8 inc
  100 over !8 inc
  33  over !8 inc
  10  over !8 inc
mem -           # [len]
mem             # [len, ptr]
1               # [len, ptr, stdin]
4 syscall3 drop # sys_write
