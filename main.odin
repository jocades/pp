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
import "core:sys/posix"

main :: proc() {
  exe := os.args[0]
  if len(os.args) < 2 {
    print_usage(exe)
    os.exit(1)
  }

  cmd := os.args[1]
  sub := os.args[1:]
  switch cmd {
  case "emu":
    opts: Emu_Opts
    flags.parse_or_exit(&opts, sub, .Unix)

    session: Session
    session_init(&session)

    program := compile_file(&session, opts.file)
    if opts.dump do dump(program.ops[:])

    emulate(program, opts)

  case "com":
    opts: Com_Opts
    flags.parse_or_exit(&opts, sub, .Unix)

    session: Session
    session_init(&session)

    program := compile_file(&session, opts.file)

    sb := strings.builder_make()
    emit(program, strings.to_writer(&sb))

    asm_out := change_file_ext(opts.file, ".s")
    err := os.write_entire_file(asm_out, strings.to_string(sb))
    if err != nil do error("failed to write file:", err)

    exe_out := change_file_ext(opts.file, ".out")
    run_cmd("clang", asm_out, "runtime.c", "-o", exe_out)

    if opts.run {
      state := run_cmd(exe_out)
      os.exit(state.exit_code)
    }

  case:
    fmt.printfln("Unkown command '%s'\n", cmd)
    print_usage(exe)
    os.exit(1)
  }
}

run_cmd :: proc(command: ..string) -> os.Process_State {
  p, serr := os.process_start({
    command = command,
    stdout = os.stdout,
    stderr = os.stderr,
  })
  if serr != nil do error("failed to start process:", serr)

  state, werr := os.process_wait(p)
  if werr != nil do error("failed to wait process:", werr)
  return state
}

error :: proc(args: ..any) -> ! {
  fmt.eprintln(..args)
  os.exit(1)
}

// === CLI ===
print_usage :: proc(exe: string) {
  fmt.eprintfln("Usage: %s <command> [options] <path>\n", exe)
  fmt.eprintln("Commands:")
  fmt.eprintfln("  com    Emulate the program in the VM")
  fmt.eprintfln("  com    Compile the program to a native executable")
}

Emu_Opts :: struct {
  file: string `args:"pos=0,required" usage:"Path to source file"`,
  dump: bool `args:"short=o" usage:"Print instructions before execution"`,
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

gather_line_starts :: proc(text: string, allocator := context.allocator) -> []int {
  line_starts := make([dynamic]int, allocator)
  append(&line_starts, 0)
  for i in 0 ..< len(text) {
    if text[i] == '\n' do append(&line_starts, i + 1)
  }
  shrink(&line_starts)
  return line_starts[:]
}

source_locate :: proc(source: Source, byte_offset: int) -> Location {
  lo := 0
  hi := len(source.line_starts) - 1
  for lo < hi {
    mid := (lo + hi + 1) >> 1
    if source.line_starts[mid] <= byte_offset do lo = mid
    else do hi = mid - 1
  }
  return {
    path = source.path,
    line = lo + 1,
    column = byte_offset - source.line_starts[lo] + 1,
  }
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

session_add_source :: proc(s: ^Session, path, text: string) -> Source_Id {
  source_id := Source_Id(len(s.sources))
  line_starts := gather_line_starts(text, s.allocator)
  append(&s.sources, {path, text, line_starts})
  return source_id
}

report_error :: proc(s: ^Session, span: Span, format: string, args: ..any) {
  s.err_count += 1
  if s.on_error != nil {
    source := s.sources[span.source_id]
    loc := source_locate(source, span.start)
    s.on_error(loc, format, ..args)
  }
}

default_error_handler :: proc(loc: Location, format: string, args: ..any) {
  fmt.eprintf("%s:%d:%d: error: ", loc.path, loc.line, loc.column)
  fmt.eprintfln(format, ..args)
}

// === LEXER ===

Token_Kind :: enum {
  EOF,
  ERROR,
  WORD,
  INTEGER,
  STRING,
}

Token_Value :: union {
  i64, // integer or char
  string, // unescaped string
}

Token :: struct {
  kind: Token_Kind,
  span: Span,
  text: string,
  value: Token_Value,
}

Lexer :: struct {
  session: ^Session,
  source_id: Source_Id,
  text: string,
  start: int,
  cursor: int,
}

lexer_is_eof :: proc(l: ^Lexer) -> bool {
  return l.cursor >= len(l.text)
}

lexer_peek :: proc(l: ^Lexer) -> u8 {
  if lexer_is_eof(l) do return 0
  return l.text[l.cursor]
}

lexer_eat :: proc(l: ^Lexer) -> u8 {
  if lexer_is_eof(l) do return 0
  ch := l.text[l.cursor]; l.cursor += 1
  return ch
}

lexer_seek :: proc(l: ^Lexer, pred: proc(_: u8) -> bool) {
  for pred(lexer_peek(l)) do lexer_eat(l)
}

lexer_current_span :: proc(l: ^Lexer) -> Span {
  return {l.source_id, l.start, l.cursor}
}

lexer_current_text :: proc(l: ^Lexer) -> string {
  return l.text[l.start:l.cursor]
}

make_token :: proc(l: ^Lexer, kind: Token_Kind, value: Token_Value = nil) -> Token {
  return {
    kind = kind,
    span = lexer_current_span(l),
    text = lexer_current_text(l),
    value = value,
  }
}

lexer_error :: proc(l: ^Lexer, format: string, args: ..any) -> Token {
  report_error(l.session, lexer_current_span(l), format, ..args)
  return {kind = .ERROR}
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

lexer_eat_word :: proc(l: ^Lexer) {
  for !is_whitespace(lexer_peek(l)) && !lexer_is_eof(l) do lexer_eat(l)
}

lexer_decode_string :: proc(l: ^Lexer) -> Token {
  // opening '"' already consumed
  b := strings.builder_make()
  ok := true

  for !lexer_is_eof(l) {
    ch := lexer_peek(l)

    if ch == '"' {
      lexer_eat(l)
      if !ok do return {kind = .ERROR} // an escape sequence might have failed
      return make_token(l, .STRING, strings.to_string(b))
    }

    // unescaped newline: stop without eating '\n' so loc stays accurate
    if ch == '\n' do break

    lexer_eat(l)
    if ch != '\\' {strings.write_byte(&b, ch); continue}

    // backslash escape sequence
    if lexer_is_eof(l) || lexer_peek(l) == '\n' do break
    esc := lexer_eat(l)
    switch esc {
    case 'n': strings.write_byte(&b, '\n')
    case 't': strings.write_byte(&b, '\t')
    case 'r': strings.write_byte(&b, '\r')
    case '\\': strings.write_byte(&b, '\\')
    case '"': strings.write_byte(&b, '"')
    case '0': strings.write_byte(&b, 0)
    case:
      span := Span{l.source_id, l.cursor - 2, l.cursor}
      report_error(l.session, span, "unknown escape sequence '\\%c'", esc)
      ok = false
    }
  }

  // reached eof or '\n' before finding '"'
  return lexer_error(l, "unterminated string literal")
}

lexer_next :: proc(l: ^Lexer) -> Maybe(Token) {
  lexer_skip_whitespace(l)
  l.start = l.cursor

  ch := lexer_eat(l)
  if ch == 0 do return nil

  switch ch {
  case '"': return lexer_decode_string(l)

  case '0' ..= '9':
    lexer_eat_word(l)
    text := lexer_current_text(l)
    value, ok := strconv.parse_i64(text)
    if !ok do return lexer_error(l, "invalid integer literal")
    return make_token(l, .INTEGER, value)

  case:
    lexer_eat_word(l)
    return make_token(l, .WORD)
  }
}

lex :: proc(s: ^Session, source_id: Source_Id) -> []Token {
  lexer := Lexer {
    session = s,
    source_id = source_id,
    text = s.sources[source_id].text,
  }

  tokens := make([dynamic]Token, s.allocator)
  for {
    tok := lexer_next(&lexer).? or_break
    if tok.kind == .ERROR do continue
    append(&tokens, tok)
  }
  append(&tokens, make_token(&lexer, .EOF))

  shrink(&tokens)
  return tokens[:]
}

// == COMPILER ==

Op_Code :: enum u8 { // odinfmt: disable

	// Literals and constants
  INT, // operand: lit i64 |> -- x
  STR, // operand: index into constant pool |> -- len ptr

  // Stack manipulation
  DUP,  // |> a -- a a
  DROP, // |> a --
  SWAP, // |> a b -- b a
  OVER, // |> a b -- a b a

  INC,  // |> a -- a+1
  DEC,  // |> a -- a-1

  // memory
  MEM,             // |> -- addr
  LOAD8, LOAD64,   // |> ptr -- val
  STORE8, STORE64, // |> val ptr --

  // syscalls
  SYSCALL1,
  SYSCALL3,

  // Debugging
  DUMP, // prints <top> |> x --

  // Arithmetic and comparison
  ADD, SUB, MUL, DIV,
  EQ, NE, GT, GE, LT, LE,

  // Control flow
  JUMP,  // operand: unconditonal jump to target IP
  JUMPZ, // operand: jump to target IP if <top> == 0

  // Procedures
  PREP_PROC, // operand: proc_id (marks entry label)
  CALL,      // operand: proc_id
  RET        // returns from procedure

} // odinfmt: enable

Op :: struct {
  code: Op_Code,
  operand: i64,
}

op_has_operand :: proc(code: Op_Code) -> bool {
  #partial switch code {
  case .INT, .STR, .JUMP, .JUMPZ, .PREP_PROC, .CALL: return true
  case: return false
  }
}

dump :: proc(ops: []Op) {
  for op, i in ops do dump_op(i, op)
}

dump_op :: proc(index: int, op: Op) {
  fmt.printf("%02d  %-9v", index, op.code)
  if op_has_operand(op.code) do fmt.printf("  %d", op.operand)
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
  code: Op_Code,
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
  {"inc", .INC},
  {"dec", .DEC},
  {".", .DUMP},
  {"mem", .MEM},
  {"@8", .LOAD8},
  {"!8", .STORE8},
  {"@64", .LOAD64},
  {"!64", .STORE64},
  {"syscall1", .SYSCALL1},
  {"syscall3", .SYSCALL3},
}

lookup_intrinsic :: proc(word: string) -> (Op_Code, bool) {
  for entry in INTRINSICS {
    if entry.name == word do return entry.code, true
  }
  return nil, false
}

Symbol_Tables :: struct {
  procs: map[string]int, // name -> proc_id
  strings: map[string]int, // string (dedup) -> index into program constants
}

Block_Kind :: enum {
  IF,
  ELSE,
  WHILE,
  DO,
}

Block :: struct {
  kind: Block_Kind,
  index: int,
}

compile :: proc(s: ^Session, source_id: Source_Id) -> Program {

  program: Program

  blocks := make([dynamic]Block, context.temp_allocator)
  symbols: Symbol_Tables
  defer free_all(context.temp_allocator)

  tokens := lex(s, source_id)

  for tok in tokens {
    switch tok.kind {
    case .INTEGER:
      num := tok.value.(i64)
      append(&program.ops, {.INT, num})

    case .STRING:
      index, exists := symbols.strings[tok.text]
      if !exists {
        index = len(program.constants)
        str := tok.value.(string)
        append(&program.constants, str)
        symbols.strings[tok.text] = index
      }
      append(&program.ops, {.STR, i64(index)})

    case .WORD: switch tok.text {
        case "if":
          append(&blocks, {.IF, len(program.ops)})
          append(&program.ops, {.JUMPZ, -1})

        case "else":
          if len(blocks) == 0 do fmt.panicf("block mismatch: 'else'")
          block := pop(&blocks)
          if block.kind != .IF {
            fmt.panicf("block mismatch: 'else' without mactching 'if'")
          }
          program.ops[block.index].operand = i64(len(program.ops)) + 1
          append(&blocks, {.ELSE, len(program.ops)})
          append(&program.ops, {.JUMP, -1})

        case "while": append(&blocks, {.WHILE, len(program.ops)})

        case "do":
          if len(blocks) == 0 do fmt.panicf("block mismatch: 'do'")
          if blocks[len(blocks) - 1].kind != .WHILE {
            fmt.panicf("block mismatch: 'do' without mactching 'while'")
          }
          append(&blocks, {.DO, len(program.ops)})
          append(&program.ops, {.JUMPZ, -1})

        case "end":
          if len(blocks) == 0 do fmt.panicf("block mismatch: 'end'")
          block := pop(&blocks)
          #partial switch block.kind {
          case .IF, .ELSE: program.ops[block.index].operand = i64(len(program.ops))
          case .DO:
            while_block := pop(&blocks)
            program.ops[block.index].operand = i64(len(program.ops)) + 1
            append(&program.ops, {.JUMP, i64(while_block.index)})
          case: fmt.panicf("unexpected opener for 'end'")
          }

        case:
          code, ok := lookup_intrinsic(tok.text)
          if !ok do fmt.panicf("unknown word '%s'", tok.text)
          append(&program.ops, {code, 0})
        }

    case .EOF:
    case .ERROR: unreachable()
    }
  }

  if len(blocks) != 0 do fmt.panicf("unclosed block")

  return program
}

compile_file :: proc(s: ^Session, path: string) -> Program {
  bytes, err := os.read_entire_file(path, s.allocator)
  if err != nil {fmt.eprintln("failed to read file:", err); os.exit(1)}
  source_id := session_add_source(s, path, string(bytes))
  return compile(s, source_id)
}

STACK_CAP :: 8192 // 64 KB data stack (8192 * sizeof(i64))
MEM_CAP :: 1024 * 1024 // 1 MB linear memory

VM :: struct {
  ops: []Op,
  ip: int,
  stack: [STACK_CAP]i64,
  sp: int,
  memory: [MEM_CAP]u8,
  mem_start: int,
  str_offsets: []i64, // constant string pool index -> offset in `memory`
}

vm: VM

check_memory_bounds :: proc(addr, size: i64) {
  if addr < 0 || size < 0 || addr + size > MEM_CAP {
    fmt.panicf("memory access out of bounds (addr=%d, size=%d)", addr, size)
  }
}

emulate :: proc(program: Program, opts: Emu_Opts) {
  mem.zero_item(&vm)
  vm.ops = program.ops[:]
  vm.str_offsets = make([]i64, len(program.constants))

  // use `memory` for constant strings with a hidden null terminator
  vm.mem_start = 1 // reserve 0 as nullptr
  for str, i in program.constants {
    if vm.mem_start + len(str) + 1 >= MEM_CAP do panic("constant string pool exceeds VM memory")
    vm.str_offsets[i] = i64(vm.mem_start)
    copy(vm.memory[vm.mem_start:], str)
    vm.memory[vm.mem_start + len(str)] = 0 // hidden null terminator
    vm.mem_start += len(str) + 1
  }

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

  put :: #force_inline proc(v: i64, n := 0) {
    vm.stack[vm.sp - 1 - n] = v
  }

  for vm.ip < len(vm.ops) {
    op := vm.ops[vm.ip]

    if opts.trace {
      fmt.printfln("--  %v", vm.stack[:vm.sp])
      fmt.printfln("@@  %v", vm.memory[:20])
      dump_op(vm.ip, op)
    }

    vm.ip += 1

    switch op.code {
    // -- constants --
    case .INT: push(op.operand)
    case .STR:
      str := program.constants[op.operand]
      push(i64(len(str))) // push len
      push(vm.str_offsets[op.operand]) // push ptr

    // -- stack ops --
    case .DUP: push(peek())
    case .DROP: pop()
    case .OVER: push(peek(1))
    case .SWAP:
      b, a := pop(), pop()
      push(b); push(a)

    case .INC: put(peek() + 1)
    case .DEC: put(peek() - 1)

    // -- mem ops --
    case .MEM: push(i64(vm.mem_start)) // push addr of start of memory

    case .STORE8:
      addr, val := pop(), pop()
      check_memory_bounds(addr, 1)
      vm.memory[addr] = u8(val & 0xff)

    case .LOAD8:
      // put(i64(vm.memory[peek()]))
      addr := pop()
      check_memory_bounds(addr, 1)
      push(i64(vm.memory[addr]))

    case .STORE64:
      addr, val := pop(), pop()
      check_memory_bounds(addr, 8)
      (^i64)(&vm.memory[addr])^ = val

    case .LOAD64:
      addr := pop()
      check_memory_bounds(addr, 8)
      push((^i64)(&vm.memory[addr])^)

    // syscalls
    case .SYSCALL1:
    case .SYSCALL3:
      sys_num := pop()
      arg1, arg2, arg3 := pop(), pop(), pop()
      switch sys_num {
      case 4:
        // macos SYS_write
        n := posix.write(posix.FD(arg1), &vm.memory[arg2], uint(arg3))
        push(i64(n))
      case: fmt.panicf("unsupported syscall3: %d", sys_num)
      }

    // -- binary ops --
    case .ADD:
      b, a := pop(), peek(); put(a + b)
    // b, a := pop(), pop(); push(a + b)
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
    case .JUMP: vm.ip = int(op.operand)
    case .JUMPZ: if pop() == 0 do vm.ip = int(op.operand)

    case .PREP_PROC:
    case .RET: break
    case .CALL:

    case: fmt.panicf("todo(%v)", op.code)
    }
  }

  if opts.trace {
    fmt.printfln("--  %v", vm.stack[:vm.sp])
    fmt.printfln("@@  %v", vm.memory[:20])
  }
}

print :: #force_inline proc(w: io.Writer, args: ..any) {
  fmt.wprintln(w, ..args, flush = false)
}

printf :: #force_inline proc(w: io.Writer, format: string, args: ..any) {
  fmt.wprintfln(w, format, ..args, flush = false)
}

@(rodata)
SETUP := """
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
"""

emit :: proc(program: Program, w: io.Writer) {
  // -- header --
  // todo: make stack and memory configurable
  print(w, ".bss\n.align 4")
  print(w, "stack: .skip 65536") // use our own stack since arm64 requires the `sp` to be 16-byte aligned
  print(w, "memory: .skip 1048576\n")

  // -- main --
  print(w, ".text\n.global _main\n.align 2\n_main:")
  // setup x28 as our data stack pointer
  print(w, "  adrp x28, stack@PAGE")
  print(w, "  add  x28, x28, stack@PAGEOFF")
  // epilogue
  print(w, "  stp x29, x30, [sp, #-16]!") // subtract 16 from sp, then store FP (x29) and link register (x30) there
  print(w, "  mov x29, sp") // point the frame pointer (x29) to this new stack frame (we dont really use locals though its good for lldb debugging)

  push :: proc(w: io.Writer, reg: string) {
    printf(w, "  str %s, [x28], #8", reg)
  }

  pop :: proc(w: io.Writer, reg: string) {
    printf(w, "  ldr %s, [x28, #-8]!", reg)
  }

  peek :: proc(w: io.Writer, reg: string, n := 0) {
    printf(w, "  ldr %s, [x28, #-%d]", reg, 8 + 8 * n)
  }

  put :: proc(w: io.Writer, reg: string, n := 0) {
    printf(w, "  str %s, [x28, #-%d]", reg, 8 + 8 * n)
  }

  bin :: proc(w: io.Writer, bin_op: string) {
    printf(w, "  ldr x9, [x28, #-8]!")
    printf(w, "  ldr x8, [x28, #-8]")
    printf(w, "  %s x8, x8, x9", bin_op)
    printf(w, "  str x8, [x28, #-8]")
    // pop(w, "x9")
    // peek(w, "x8")
    // printf(w, "  %s x8, x8, x9", bin_op)
    // put(w, "x8")
  }

  cmp :: proc(w: io.Writer, cmp_op: string) {
    printf(w, "  ldr x9, [x28, #-8]!")
    printf(w, "  ldr x8, [x28, #-8]")
    printf(w, "  cmp x8, x9")
    printf(w, "  cset x8, %s", cmp_op)
    printf(w, "  str x8, [x28, #-8]")
  }

  mov_imm :: proc(w: io.Writer, reg: string, n: i64) {
    // fast path: fits in signed or unsigned 16-bit immediate
    if n >= -65536 && n <= 65535 {
      printf(w, "  mov %s, #%d", reg, n)
      return
    }

    // general 64-bit path (2–4 instructions): load 16-bit chunks
    u := transmute(u64)n
    first := true
    for shift := u32(0); shift < 64; shift += 16 {
      chunk := (u >> shift) & 0xffff
      if chunk == 0 && !first do continue

      if first {
        printf(w, "  movz %s, #0x%x, lsl #%d", reg, chunk, shift)
        first = false
      } else {
        printf(w, "  movk %s, #0x%x, lsl #%d", reg, chunk, shift)
      }
    }
  }

  for op, ip in program.ops {
    printf(w, "LOP_%d: ; %v", ip, op)
    switch op.code {
    // -- constants --
    case .INT:
      mov_imm(w, "x8", op.operand)
      printf(w, "  str x8, [x28], #8")
    case .STR:
      str := program.constants[op.operand]
      mov_imm(w, "x8", i64(len(str)))
      push(w, "x8")
      printf(w, "  adrp x8, LSTR_%d@PAGE", op.operand)
      printf(w, "  add  x8, x8, LSTR_%d@PAGEOFF", op.operand)
      push(w, "x8")

    // -- stack ops --
    case .DUP:
      printf(w, "  ldr x8, [x28, #-8]")
      printf(w, "  str x8, [x28], #8")

    case .DROP: printf(w, "  sub x28, x28, #8")

    case .SWAP:
      // peek(w, "x9", 0); peek(w, "x8", 1)
      // put(w, "x9", 1); put(w, "x8", 0)
      printf(w, "  ldr x9, [x28, #-8]")
      printf(w, "  ldr x8, [x28, #-16]")
      printf(w, "  str x9, [x28, #-16]")
      printf(w, "  str x8, [x28, #-8]")

    case .OVER:
      peek(w, "x8", 1)
      push(w, "x8")

    case .DUMP:
      printf(w, "  ldr x0, [x28, #-8]!")
      printf(w, "  bl _dump") // provided in `runtime.c`

    case .INC:
      printf(w, "  ldr x8, [x28, #-8]")
      printf(w, "  add x8, x8, #1")
      printf(w, "  str x8, [x28, #-8]")
    case .DEC:
      printf(w, "  ldr x8, [x28, #-8]")
      printf(w, "  sub x8, x8, #1")
      printf(w, "  str x8, [x28, #-8]")

    // -- mem ops --
    case .MEM:
      print(w, "  adrp x8, memory@PAGE")
      print(w, "  add  x8, x8, memory@PAGEOFF")
      print(w, "  str  x8, [x28], #8")
    case .STORE8:
      pop(w, "x8") // addr
      pop(w, "x9") // val
      print(w, "  strb w9, [x8]") // write lowest 8 bits of x9 to [x8]
    case .LOAD8:
      peek(w, "x8") // addr
      print(w, "  ldrb w8, [x8]") // load 1 byte, zero-exending 8..63 of x8
      put(w, "x8")
    case .STORE64:
      pop(w, "x8")
      pop(w, "x9")
      print(w, "  str x9, [x8]")
    case .LOAD64:
      peek(w, "x8")
      print(w, "  ldr x8, [x8]")
      put(w, "x8")

    // -- syscalls --
    case .SYSCALL1:
    case .SYSCALL3:
      pop(w, "x16") // sys_num
      pop(w, "x0") // args
      pop(w, "x1")
      pop(w, "x2")
      print(w, "  svc #0x80")
      push(w, "x0")

    // -- binary ops --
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

    // -- control flow --
    case .JUMP: printf(w, "  b LOP_%d", op.operand)
    case .JUMPZ:
      printf(w, "  ldr x8, [x28, #-8]!")
      printf(w, "  cbz x8, LOP_%d", op.operand)

    case .PREP_PROC:
    case .CALL:
    case .RET:
    }
  }

  printf(w, "LOP_%d:", len(program.ops))
  print(w, "  ldp x29, x30, [sp], #16")
  print(w, "  mov x0, #0")
  print(w, "  ret\n")

  // -- rodata --
  if len(program.constants) != 0 {
    print(w, ".section __TEXT,__const")
    for str, i in program.constants {
      fmt.wprintf(w, "LSTR_%d: .byte ", i, flush = false)
      for b in transmute([]u8)str do fmt.wprintf(w, "%d, ", b, flush = false)
      print(w, "0") // hidden null terminator
    }
  }

  io.flush(w)
}
