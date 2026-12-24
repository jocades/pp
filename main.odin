package main

import "core:flags"
import "core:fmt"
import "core:io"
import "core:mem"
import vmem "core:mem/virtual"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"

error :: proc(args: ..any) -> ! {
  fmt.eprintln(..args)
  os.exit(1)
}

main :: proc() {
  exe := os.args[0]
  if len(os.args) < 2 {
    print_usage(exe)
    os.exit(1)
  }

  cmd := os.args[1]
  sub := os.args[1:]
  switch cmd {
  case "sim":
    opts: Sim_Opts
    flags.parse_or_exit(&opts, sub, .Unix)

    program := compile_file(opts.file)
    execute(program, opts)

  case "com":
    opts: Com_Opts
    flags.parse_or_exit(&opts, sub, .Unix)

    program := compile_file(opts.file)

    sb := strings.builder_make()
    emit(program, strings.to_writer(&sb))

    asm_out := change_file_ext(opts.file, ".asm")
    err := os.write_entire_file(asm_out, strings.to_string(sb))
    if err != nil do error("failed to write file:", err)

    exe_out := remove_file_ext(opts.file)
    p, serr := os.process_start({
      command = {"clang", asm_out, "runtime.c", "-o", exe_out},
      stdout = os.stdout,
      stderr = os.stderr,
    })
    if serr != nil do error("failed to start process:", serr)

    state, werr := os.process_wait(p)
    if werr != nil do error("failed to wait process:", werr)

  case:
    fmt.printfln("Unkown command '%s'\n", cmd)
    print_usage(exe)
    os.exit(1)
  }
}

// === CLI ===
print_usage :: proc(exe: string) {
  fmt.eprintfln("Usage: %s <command> [options] <path>\n", exe)
  fmt.eprintln("Commands:")
  fmt.eprintfln("  sim    Simulate the program in the VM", exe)
  fmt.eprintfln("  com    Compile the program to a native executable", exe)
}

Sim_Opts :: struct {
  file: string `args:"pos=0,required" usage:"Path to source file"`,
  trace: bool `args:"short=t" usage:"Print VM stack and instructions during execution"`,
  stack_size: int `args:"short=s" usage:"Data stack capacity (default: 1024)"`,
}

Com_Opts :: struct {
  file: string `args:"pos=0,required" usage:"Path to the source file"`,
  output: string `args:"short=o" usage:"Output binary file path"`,
  run: bool `args:"short=r" usage:"Assemble, link, and execute immediately after compiling"`,
}

change_file_ext :: proc(path, new_ext: string, alloc := context.allocator) -> string {
  dir := filepath.dir(path)
  stem := filepath.stem(path)

  name := strings.concatenate({stem, new_ext}, alloc)
  defer delete(name)
  out, err := filepath.join({dir, name}, alloc)

  if err != nil do error(err)
  return out
}

remove_file_ext :: proc(path: string, alloc := context.allocator) -> string {
  return change_file_ext(path, "", alloc)
}

// === SOURCE ===

Source_Id :: distinct u32

Source :: struct {
  path: string,
  text: string,
  line_starts: []int,
}

Span :: struct {
  source_id: Source_Id,
  start: int,
  end: int,
}

Location :: struct {
  path: string,
  line: int,
  column: int,
}

// === SESSION ===

Error_Handler :: #type proc(loc: Location, format: string, args: ..any)

Session :: struct {
  arena: vmem.Arena,
  allocator: mem.Allocator,
  sources: [dynamic]Source,
  on_error: Error_Handler,
  err_count: int,
}

session_init :: proc(s: ^Session, on_error := default_error_handler) {
  ensure(vmem.arena_init_growing(&s.arena) == nil)
  s.allocator = vmem.arena_allocator(&s.arena)
  s.sources = make([dynamic]Source, s.allocator)
  s.on_error = default_error_handler
  s.err_count = 0
}

default_error_handler :: proc(loc: Location, format: string, args: ..any) {
  fmt.eprintf("%s:%d:%d: error: ", loc.path, loc.line, loc.column)
  fmt.eprintfln(format, ..args)
}

// === LEXER ===

Token_Kind :: enum {
  ERROR,
  WORD,
  INTEGER,
  STRING,
}

Token :: struct {
  kind: Token_Kind,
  text: string,
  span: Span,
}

Lexer :: struct {
  session: ^Session,
  src_id: Source_Id,
  text: string,
  start: int,
  cursor: int,
}

lexer_init :: proc(text: string) -> Lexer {
  return {
    text = text,
  }
}

lexer_is_eof :: proc(l: ^Lexer) -> bool {
  return l.cursor >= len(l.text)
}

lexer_eat :: proc(l: ^Lexer) -> u8 {
  if lexer_is_eof(l) do return 0
  ch := l.text[l.cursor]; l.cursor += 1
  return ch
}

lexer_peek :: proc(l: ^Lexer) -> u8 {
  if lexer_is_eof(l) do return 0
  return l.text[l.cursor]
}

lexer_seek :: proc(l: ^Lexer, pred: proc(_: u8) -> bool) {
  for pred(lexer_peek(l)) do lexer_eat(l)
}

is_whitespace :: proc(ch: u8) -> bool {
  switch ch {
  case ' ', '\r', '\t', '\n': return true
  case: return false
  }
}

is_digit :: proc(ch: u8) -> bool {
  return ch >= '0' && ch <= '9'
}

lexer_skip_whitespace :: proc(l: ^Lexer) {
  for {
    ch := lexer_peek(l)
    switch ch {
    case '#': for lexer_peek(l) != '\n' && !lexer_is_eof(l) do lexer_eat(l)
    case: if is_whitespace(ch) do lexer_eat(l)
        else do return
    }
  }
}

make_token :: proc(l: ^Lexer, kind: Token_Kind) -> Token {
  return {
    kind = kind,
    text = l.text[l.start:l.cursor],
  }
}

lexer_next :: proc(l: ^Lexer) -> Maybe(Token) {
  lexer_skip_whitespace(l)
  l.start = l.cursor

  ch := lexer_eat(l)
  if ch == 0 do return nil

  switch ch {
  case '"': panic("todo(lex-string)")
  case '0' ..= '9':
    lexer_seek(l, is_digit)
    return make_token(l, .INTEGER)
  case:
    for !is_whitespace(lexer_peek(l)) && !lexer_is_eof(l) do lexer_eat(l)
    return make_token(l, .WORD)
  }
}

// == COMPILER ==

Op_Kind :: enum u8 { // odinfmt: disable

	// Literals and constants
  INT, // operand: lit i64
  STR, // operand: index into constant pool

  // Stack manipulation
  DUP,  // a -- a a
  DROP, // a --
  SWAP, // a b -- b a
  OVER, // a b -- a b a

  // Debugging
  DUMP, // prints <top>

  // Arithmetic and comparison
  ADD, SUB, MUL, DIV,
  EQ, NE, GT, GE, LT, LE,

  // Control flow
  IF,    // operand: jump target IP if <top> == 0
  ELSE,  // operand: unconditonal jump to target IP
  WHILE, // marker label for loop start
  DO,    // operand: jump target IP past `END` if <top> == 0
  END,   // operand: jupm target IP (back to `WHILE` if closing a loop, else 0)

  // Procedures
  PREP_PROC, // operand: proc_id (marks entry label)
  CALL,      // operand: proc_id
  RET        // returns from procedure

} // odinfmt: enable

Op :: struct {
  kind: Op_Kind,
  operand: i64,
}

op_has_operand :: proc(kind: Op_Kind) -> bool {
  #partial switch kind {
  case .INT, .STR, .IF, .ELSE, .DO, .END, .PREP_PROC, .CALL: return true
  case: return false
  }
}

dump :: proc(ops: []Op) {
  for op, i in ops do dump_op(i, op)
}

dump_op :: proc(index: int, op: Op) {
  fmt.printf("%02d  %-9v", index, op.kind)
  if op_has_operand(op.kind) do fmt.printf("  %d", op.operand)
  fmt.print("\n")
}

Proc_Info :: struct {
  name: string,
  ip: int, // IP in `Program.ops` - where this proc starts
  loc: Location,
}

Program :: struct {
  ops: [dynamic]Op,
  constants: [dynamic]string,
  procs: [dynamic]Proc_Info,
}

Intrinsic_Entry :: struct {
  name: string,
  kind: Op_Kind,
}

INTRINSICS :: []Intrinsic_Entry {
  {"+", .ADD},
  {"-", .SUB},
  {"*", .MUL},
  {"div", .DIV},
  {"=", .EQ},
  {"!=", .NE},
  {"<", .LT},
  {">", .GT},
  {"<=", .LE},
  {">=", .GE},
  {"dup", .DUP},
  {"drop", .DROP},
  {"swap", .SWAP},
  {"over", .OVER},
  {".", .DUMP},
  // {"@8", .LOAD8},
  // {"!8", .STORE8},
  // {"@64", .LOAD64},
  // {"!64", .STORE64},
  // {"syscall1", .SYSCALL1},
  // {"syscall3", .SYSCALL3},
}

lookup_intrinsic :: proc(word: string) -> (Op_Kind, bool) {
  for entry in INTRINSICS {
    if entry.name == word do return entry.kind, true
  }
  return nil, false
}

compile :: proc(text: string) -> Program {
  program: Program

  blocks := make([dynamic]int, context.temp_allocator)
  defer free_all(context.temp_allocator)

  l := lexer_init(text)
  for {
    tok := lexer_next(&l).? or_break

    switch tok.kind {
    case .INTEGER:
      num, ok := strconv.parse_i64(tok.text)
      ensure(ok)
      append(&program.ops, {.INT, num})

    case .WORD: switch tok.text {
        case "if":
          append(&blocks, len(program.ops))
          append(&program.ops, {.IF, 0})

        case "end":
          if len(blocks) == 0 do fmt.panicf("block mismatch")

          index := pop_dynamic_array(&blocks)
          op := &program.ops[index]

          #partial switch op.kind {
          case .IF:
            op.operand = i64(len(program.ops))
            append(&program.ops, {.END, 0})
          case: fmt.panicf("unexpected opener for 'end'")
          }

        case:
          kind, ok := lookup_intrinsic(tok.text)
          if !ok do fmt.panicf("unknown word '%s'", tok.text)
          append(&program.ops, {kind, 0})
        }

    case .ERROR:
    case .STRING:
    }
  }

  return program
}

compile_file :: proc(path: string) -> Program {
  bytes, err := os.read_entire_file(path, context.allocator)
  if err != nil {fmt.eprintln("failed to read file:", err); os.exit(1)}
  return compile(string(bytes))
}

STACK_CAP :: 8192 // 64 KB
MEM_CAP :: 1024 * 1024 // 1 MB linear memory

VM :: struct {
  ops: []Op,
  ip: int,
  stack: [STACK_CAP]i64,
  sp: int,
}

vm: VM

push :: #force_inline proc(v: i64) {
  vm.stack[vm.sp] = v
  vm.sp += 1
}

pop :: #force_inline proc() -> i64 {
  vm.sp -= 1
  return vm.stack[vm.sp]
}

peek :: #force_inline proc(n := 0) -> i64 {
  return vm.stack[vm.sp - 1 - n]
}

put :: #force_inline proc(n: int, v: i64) {
  vm.stack[vm.sp - 1 - n] = v
}

execute :: proc(program: Program, opts: Sim_Opts) {
  vm.ops = program.ops[:]
  vm.ip = 0
  vm.stack = {}
  vm.sp = 0

  for vm.ip < len(vm.ops) {
    op := vm.ops[vm.ip]

    if opts.trace {
      fmt.printfln("--  %v", vm.stack[:vm.sp])
      dump_op(vm.ip, op)
    }

    vm.ip += 1

    #partial switch op.kind {
    // -- constants --
    case .INT: push(op.operand)
    case .STR:

    // -- stack ops --
    case .DUP: push(peek())
    case .DROP: pop()
    case .OVER: push(peek(1))
    case .SWAP:
      b, a := pop(), pop()
      push(b); push(a)

    // -- binary ops --
    case .ADD:
      b, a := pop(), pop(); push(a + b)
    case .SUB:
      b, a := pop(), pop(); push(a - b)
    case .MUL:
      b, a := pop(), pop(); push(a * b)
    case .DIV:
      b, a := pop(), pop(); push(a / b) // todo: runtime error when `b = 0`
    case .EQ:
      b, a := pop(), pop(); push(i64(a == b))
    case .NE:
      b, a := pop(), pop(); push(i64(a != b))
    case .GT:
      b, a := pop(), pop(); push(i64(a > b))
    case .GE:
      b, a := pop(), pop(); push(i64(a >= b))
    case .LT:
      b, a := pop(), pop(); push(i64(a < b))
    case .LE:
      b, a := pop(), pop(); push(i64(a <= b))

    case .DUMP: fmt.println(pop())

    // -- control flow --
    case .IF: if pop() == 0 do vm.ip = int(op.operand)
    case .END: if op.operand != 0 do vm.ip = int(op.operand)

    case .ELSE:
    case .WHILE:
    case .DO:

    case .PREP_PROC:
    case .RET: break
    case .CALL:

    case: fmt.panicf("todo(%v)", op.kind)
    }
  }
}

print :: #force_inline proc(w: io.Writer, args: ..any) {
  fmt.wprintln(w, ..args, flush = false)
}

printf :: #force_inline proc(w: io.Writer, format: string, args: ..any) {
  fmt.wprintfln(w, format, ..args, flush = false)
}

emit :: proc(program: Program, w: io.Writer) {
  // use our own stack since arm64 requires the `sp` to be 16-byte aligned,
  // this way we have more control and do not waste space.
  // from now on our 'data stack pointer' will be called `dsp`
  _stack := """
    .bss
    .align 4
    stack: .skip 65536
    """

  // load the address of the data stack into register x28
  _main := """
    .text
    .global _main
    .align 2
    _main:
      adrp x28, stack@PAGE
      add  x28, x28, stack@PAGEOFF
      stp x29, x30, [sp, #-16]!
      mov x29, sp
    """

  print(w, _stack)
  print(w, _main)

  push :: proc(w: io.Writer, reg: string) {
    printf(w, "  str %s, [x28], #8", reg)
  }

  pop :: proc(w: io.Writer, reg: string) {
    printf(w, "  ldr %s, [x28, #-8]!", reg)
  }

  peek :: proc(w: io.Writer, reg: string, n := 1) {
    printf(w, "  ldr %s, [x28, #-%d]", reg, 8 * n)
  }

  bin :: proc(w: io.Writer, bin_op: string) {
    printf(w, "  ldr x9, [x28, #-8]!")
    printf(w, "  ldr x8, [x28, #-8]")
    printf(w, "  %s x8, x8, x9", bin_op)
    printf(w, "  str x8, [x28, #-8]")
  }

  cmp :: proc(w: io.Writer, cmp_op: string) {
    printf(w, "  ldr x9, [x28, #-8]!")
    printf(w, "  ldr x8, [x28, #-8]")
    printf(w, "  cmp x8, x9")
    printf(w, "  cset x8, %s", cmp_op)
    printf(w, "  str x8, [x28, #-8]")
  }

  for op, ip in program.ops {
    printf(w, "LOP_%d: ; %v", ip, op)
    switch op.kind {
    case .INT:
      printf(w, "  mov x8, #%d", op.operand)
      printf(w, "  str x8, [x28], #8") // store x0 at dsp, then increment dsp by a word
    case .STR:

    case .DUP:
    case .DROP:
    case .SWAP:
    case .OVER:
    case .DUMP:
      printf(w, "  ldr x0, [x28, #-8]!")
      printf(w, "  bl _dump") // provided in `runtime.c`

    case .ADD: bin(w, "add")
    case .SUB: bin(w, "sub")
    case .MUL: bin(w, "mul")
    case .DIV: panic("todo(divmod?)")

    case .EQ: cmp(w, "eq")
    case .NE: cmp(w, "ne")
    case .GT: cmp(w, "gt")
    case .GE: cmp(w, "ge")
    case .LT: cmp(w, "lt")
    case .LE: cmp(w, "le")

    case .IF:
      printf(w, "  ldr x8, [x28, #-8]!")
      printf(w, "  cbz x8, LOP_%d", op.operand)

    case .END: if op.operand != 0 do printf(w, "  b .LOP_%d", op.operand)

    case .ELSE:
    case .WHILE:
    case .DO:
    case .PREP_PROC:
    case .CALL:
    case .RET:
    }
  }

  print(w, "  ldp x29, x30, [sp], #16")
  print(w, "  mov x0, #0")
  print(w, "  ret")
  // for now just return the top of the stack
  // printfln(w, "  ldr x0 [x28, #-8]")
  // printfln(w, "  ret")
  // printf(w, "  ldr x0, [x28, #-8]") // exit code
  // printf(w, "  mov x16, #2") // sycall#1 = SYS_exit
  // printf(w, "  svc #0x80") // interrupt

  io.flush(w)
}
