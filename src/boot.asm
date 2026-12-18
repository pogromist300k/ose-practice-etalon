;======================= LOAD KERNEL =======================

[BITS 16]

cli
mov CX, 1                    ; CH: cylinder number (C)  CL: sector number (S)
xor DH, DH                   ; DH: head number (H)      DL: drive number
mov AX, 0x07C0               ;
mov ES, AX                   ; ES:BX buffer
xor BX, BX                   ;
mov SI, (N + 511) / 512 + 1  ; SI == number of sectors to read + 1
mov SS, BX
mov SP, 0x7C00

next_sector:
  sub SI, 1
  jz  switch_pm
  mov AX, ES       ;
  add AX, 0x20     ; buffer += 512b
  mov ES, AX       ;
  inc CL
  cmp CL, 19
  jne read
    mov CL, 1      ; CH: cylinder number (C)  CL: sector number (S)
    add CH, DH
    btc DX, 8      ; DH: head number (H)      DL: drive number
read:
  mov AX, 0x0201   ; AH: 2 (read from drive)  AL: 1 (read one sector 512b)
  int 0x13         ; C == error happend
  jnc next_sector

error:
  jmp $

;================ SWITCH TO PROTECTED MODE =================

switch_pm:
xor  AX, AX
mov  DS, AX
lgdt [GDT_descriptor]

cld

mov EAX, CR0
bts EAX, 0
mov CR0, EAX

jmp CODE_SELECTOR_KERNEL:next
next:

[BITS 32]

;          ID PL
mov AX, 0b101000  ; TSS selector
ltr AX

mov AX, DATA_SELECTOR_KERNEL
mov DS, AX
mov ES, AX
mov FS, AX
mov GS, AX
mov SS, AX

[EXTERN kernel_entry]
; void kernel_entry()
call kernel_entry

;================ GLOBAL DESCRIPTORS TABLE =================

%define TSS_BASE (0x7C00 + (TSS - $$))

GDT_descriptor:
  dw GDT_end - GDT - 1
  dd GDT

align 8

;                   47                    32
; ******** G******* P PL S E*[R/W]* ********

[GLOBAL GDT]
GDT:
  dq 0
  dq 0x00CF9A000000FFFF  ; code kernel G=1, P=1, DPL=00, S=1, E=1, R=1
  dq 0x00CF92000000FFFF  ; data kernel G=1, P=1, DPL=00, S=1, E=0, W=1
  dq 0x00CFFA000000FFFF  ; code user   G=1, P=1, DPL=11, S=1, E=1, R=1
  dq 0x00CFF2000000FFFF  ; data user   G=1, P=1, DPL=11, S=1, E=0, W=1

TSS_descriptor:
  dw TSS_end - TSS - 1        ; limit
  dw TSS_BASE & 0xFFFF        ; base 15:00
  db (TSS_BASE >> 16) & 0xFF  ; base 23:16
  db 0b10001001               ; P=1, DPL=00, S=0, Type=1001
  db 0b00000000               ; G=0
  db (TSS_BASE >> 24) & 0xFF  ; base 31:24
GDT_end:

TSS:
  times (4) db 0
  dd 0x7C00                ; ESP0
  dw DATA_SELECTOR_KERNEL  ; SS0
  times (92) db 0
  dw 0xFFFF                ; "I/O Map Base Address"
TSS_end:

;======================== UTILITIES ========================

[GLOBAL loop]
; void loop(size_t cycles)
loop:
  mov ECX, dword[ESP + 4]
  test ECX, ECX
  jz .ret
 .loop:
    loop .loop
 .ret:
  ret

[GLOBAL endless_loop]
; void endless_loop()
endless_loop:
  jmp endless_loop

;-------------------------- PORTS --------------------------

[GLOBAL in]
; byte in(word port)
in:
  mov DX, word[ESP + 4]
  in  AL, DX
  ret

[GLOBAL out]
; void out(word port, byte value)
out:
  mov DX, word[ESP + 4]
  mov AL, byte[ESP + 8]
  out DX, AL
  ret

;--------------------------- CPU ---------------------------

[GLOBAL cli]
; void cli()
cli:
  cli
  ret

[GLOBAL sti]
; void sti()
sti:
  sti
  ret

[GLOBAL halt]
; void hlt()
halt:
  cli
  hlt

;------------------------- MEMORY --------------------------

[GLOBAL memmove]
; void* memmove(void* dst, const void* src, size_t n)
memmove:
  push EDI
  push ESI
  mov  EDI, dword[ESP + 12]
  mov  ESI, dword[ESP + 16]
  mov  ECX, dword[ESP + 20]
  push EDI
  cmp  EDI, ESI
  jb  .move
  lea  EDI, [EDI + ECX - 1]
  lea  ESI, [ESI + ECX - 1]
  std
 .move:
  rep  movsb
  cld
  pop  EAX
  pop  ESI
  pop  EDI
  ret

[GLOBAL memset]
; void* memset(void* dst, int b, size_t n)
memset:
  push EDI
  mov  EDI, dword[ESP +  8]
  mov   AL,  byte[ESP + 12]
  mov  ECX, dword[ESP + 16]
  push EDI
  rep  stosb
  pop  EAX
  pop  EDI
  ret

[GLOBAL memsetw]
; void* memsetw(void* dst, int w, size_t n)
memsetw:
  push EDI
  mov  EDI, dword[ESP +  8]
  mov   AX,  word[ESP + 12]
  mov  ECX, dword[ESP + 16]
  push EDI
  rep  stosw
  pop  EAX
  pop  EDI
  ret

times 510-($-$$) db 0
dw 0xAA55
