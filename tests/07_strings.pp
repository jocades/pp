"foo" . .

"hello\n" 1 4 syscall3

"abc" while over 0 > do
  1 over
  1 4 syscall3 drop
  inc           # inc ptr
  swap dec swap # dec len
end drop drop

mem 10 over !8
1 swap 1 4 syscall3 drop
