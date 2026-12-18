#include "printer.h"
#include "pic.h"
#include "interrupts.h"
#include "cpu.h"
#include "utils.h"
#include "allocator.h"

#define USER_STACK_SIZE 4096
#define EXPERIMENT      1

void enter_userspace(void(*uentry)(), byte* ustack);
void experiment_8();
void experiment_9();
void experiment_10();

volatile int global = 0;

static void test_syscall_42(Context* ctx) {
  printf("%d ", ctx->EAX);
  return;
}

static void test_timer_handler() {}

static void user_entry() {
  printf(" Hello from ring 3!\n");
  endless_loop();
}

void test() {
  printer_init_color(VGA_LIGHT_BLUE, VGA_WHITE);
  printf("================================================================================\n");
  printf("                                TEST: USERSPACE #%-2u                             ", EXPERIMENT);
  printf("================================================================================\n");
  sleep_visual(5);

  interrupts_init(INTERRUPT_GATE);
  pic_init(true);

  timer_handler = test_timer_handler;
  pic_enable(PIC_TIMER);

  syscall_42 = test_syscall_42;

  enter_userspace(user_entry, (byte*)malloc_undead(USER_STACK_SIZE, 16) + USER_STACK_SIZE);
}
