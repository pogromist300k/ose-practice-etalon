#ifndef INCLUDE_GUARD_INTERRUPTS_H
#define INCLUDE_GUARD_INTERRUPTS_H

#include "def.h"

typedef enum {
  INTERRUPT_GATE = 0b110,
  TRAP_GATE      = 0b111
} GateType;

typedef enum {
  KERNEL = 0b00,
  USER   = 0b11
} DPL;

typedef struct {
  u32 EDI;
  u32 ESI;
  u32 EBP;
  u32 ESP;
  u32 EBX;
  u32 EDX;
  u32 ECX;
  u32 EAX;
  u32 GS;
  u32 FS;
  u32 ES;
  u32 DS;
  u32 vector;
  u32 err_code;
  u32 EIP;
  u32 CS;
  u32 EFLAGS;
} Context;

void interrupts_init(GateType type);
extern void(*timer_handler)();
extern void(*keyboard_handler)();
extern void(*syscall_42)(Context* ctx);

#endif
