#include "interrupts.h"
#include "pic.h"
#include "vector_pushers.h"
#include "allocator.h"
#include "panic.h"
#include "string.h"

//============================================= INITIALIZATION =============================================

#define IDS_NUM       256
#define ID_SIZE       8
#define IDT_ALIGNMENT 8

#pragma pack(push, 1)

typedef struct {
  u16      offset_0_15  : 16;
  u16      selector     : 16;
  u8       reserved     :  5;
  u8       fixed_37_39  :  3;
  GateType type         :  3;
  u8       D            :  1;
  u8       fixed_44     :  1;
  DPL      DPL          :  2;
  u8       P            :  1;
  u16      offset_48_63 : 16;
} ID;

typedef struct {
  u16 limit : 16;
  u32 base  : 32;
} IDTR;

#pragma pack(pop)

//----------------------------------------------------------------------------------------------------------

void lidt(IDTR* ptr);

void interrupts_init(GateType type) {
  void(*pushers[IDS_NUM])() = PUSHERS_ARR;
  ID* idt = malloc_undead(IDS_NUM * ID_SIZE, IDT_ALIGNMENT);
  for (size_t i = 0; i < IDS_NUM; i++) {
    idt[i] = (ID){
      .offset_0_15  = (u16)((uintptr_t)pushers[i]),
      .selector     = CODE_SELECTOR_KERNEL,
      .type         = type,
      .D            = 1,
      .DPL          = KERNEL,
      .P            = 1,
      .offset_48_63 = (u16)(((uintptr_t)pushers[i] >> 16)),
    };
  }
  lidt(&(IDTR){
    .limit = IDS_NUM * ID_SIZE - 1,
    .base  = (u32)(uintptr_t)idt
  });
  idt[42].DPL = USER;
}

//================================================ HANDLING ================================================

#define EFLAGS_STR_SIZE 68

static const char context_fmt[] = 
  " Unhandled interrupt #%u at %#06x:%#010x\n\n"
  " EAX | %#010x | EBX | %#010x | ECX | %#010x | EDX | %#010x\n"
  " ESP | %#010x | EBP | %#010x | ESI | %#010x | EDI | %#010x\n"
  " DS  | %#06x     | ES  | %#06x     | FS  | %#06x     | GS  | %#06x\n\n"
  " Error Code: %s\n\n"
  "         RESERVED   ID VIP VIF AC VM RF  NT IOPL OF DF IF TF SF ZF  AF  PF  CF\n"
  " EFLAGS: %s";

static const char eflags_pattern[] = "********** *   *   *  *  *  * * *   **  *  *  *  *  *  * * * * * * *";

//----------------------------------------------------------------------------------------------------------

static char* EFLAGS_to_str(u32 EFLAGS, char* buff) {
  strcpy(buff, eflags_pattern);
  for (size_t i = EFLAGS_STR_SIZE; i-- > 0;) {
    if (buff[i] != '*')
      continue;
    buff[i] = '0' + (char)(EFLAGS % 2);
    EFLAGS /= 2;
  }
  return buff;
}

static bool has_err_code(u32 vector) {
  switch(vector) {
  case 8:
  case 10:
  case 11:
  case 12:
  case 13:
  case 14:
  case 17:
  case 21:
    return true;
  default:
    return false;
  }
}

static void timer_handler_std() {}
static void keyboard_handler_std() {}
static void syscall_42_std(Context* ctx) {}

void(*timer_handler)()      = timer_handler_std;
void(*keyboard_handler)()   = keyboard_handler_std;
void(*syscall_42)(Context*) = syscall_42_std;

void interrupt_handler(Context* ctx) {
  switch (ctx->vector) {

  case 42:
    syscall_42(ctx);
    return;

  case PIC_VECTORS + PIC_TIMER:
    timer_handler();
    return;

  case PIC_VECTORS + PIC_KEYBOARD:
    keyboard_handler();
    return;

  default:
    char err_code_str[DIGITS_MAX_16 + 3] = "None";
    if (has_err_code(ctx->vector)) {
      err_code_str[0] = '0';
      err_code_str[1] = 'x';
      uint_to_str(ctx->err_code, err_code_str + 2, BASE_16);
    }
    char eflags_str[EFLAGS_STR_SIZE + 1];
    kernel_panic(context_fmt, 
      ctx->vector, ctx->CS, ctx->EIP,
      ctx->EAX, ctx->EBX, ctx->ECX, ctx->EDX,
      ctx->ESP, ctx->EBP, ctx->ESI, ctx->EDI,
      ctx->DS, ctx->ES, ctx->FS, ctx->GS,
      err_code_str,
      EFLAGS_to_str(ctx->EFLAGS, eflags_str)
    );
  }
}
