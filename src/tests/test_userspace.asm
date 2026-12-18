[BITS 32]

[GLOBAL enter_userspace]
; void enter_userspace(void(*uentry)(), byte* ustack)
enter_userspace:
  mov ECX, [ESP + 4]  ; uentry
  mov EDX, [ESP + 8]  ; ustack
  sub EDX, 4          ; "ret addr"

  mov AX, DATA_SELECTOR_USER
  mov DS, AX
  mov ES, AX
  mov FS, AX
  mov GS, AX

  push DATA_SELECTOR_USER ; SS
  push EDX                ; ESP
  push 0x202              ; EFLAGS: IOPL=0 IF=1
  push CODE_SELECTOR_USER ; CS
  push ECX                ; EIP
  iret

[EXTERN printf]
[EXTERN global]
[EXTERN GDT]

[GLOBAL experiment_8]
experiment_8:
  sub  ESP, 4
  add  dword[global], 1
  times 10000 nop
  mov  EAX, [global]
  test EAX, EAX
  jz  .gotcha
    push EAX
    push fmt_global
    call printf
    add  ESP, 12
    jmp  experiment_8
 .gotcha:
    push gotcha
    push fmt_gotcha
    call printf
    jmp  $

fmt_global:
db "%d ", 0
fmt_gotcha:
db "%s", 0
gotcha:
db "GOTCHA!", 0

[GLOBAL experiment_9]
experiment_9:
  and byte [GDT + 8 + 5], 0x7F
  jmp $

[GLOBAL experiment_10]
experiment_10:
  mov EAX, [global]
  inc EAX
  mov [global], EAX
  int 42
  jmp experiment_10
