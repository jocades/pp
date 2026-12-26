104 mem 0 + !8 # 'h'
105 mem 1 + !8 # 'i'
10  mem 2 + !8 # '\n'

0 while dup 3 < do
  dup mem + @8 .
  inc
end drop

# sys_write#4(fd=1, ptr=mem, count=3) -> write_count
3 mem 1 4 syscall3 drop


#mem
#  'H'  over !8 inc 
#  'e'  over !8 inc
#  'l'  over !8 inc
#  'l'  over !8 inc
#  'o'  over !8 inc
#  '\n' over !8 inc
#mem -
