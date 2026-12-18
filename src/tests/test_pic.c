#include "pic.h"
#include "interrupts.h"
#include "ports.h"
#include "cpu.h"
#include "printer.h"
#include "utils.h"

#define EXPERIMENT 18
#define AEOI       false

static unsigned count = 0;

static void tmp_timer_handler() {
  printf(" %u", count);
  endless_loop();
}

static void tmp_keyboard_handler() {
  printf(" %x", in(0x60));
  pic_EOI(PIC_KEYBOARD);
}



void test() {
  printer_init_color(VGA_LIGHT_MAGENTA, VGA_WHITE);
  printf("================================================================================\n");
  printf("                                TEST: PIC 8259 #%-2u                              ", EXPERIMENT);
  printf("================================================================================\n");
  sleep_visual(5);

  timer_handler    = tmp_timer_handler;
  keyboard_handler = tmp_keyboard_handler;

  interrupts_init(TRAP_GATE);

  pic_init(AEOI);
  pic_enable(PIC_TIMER);
  pic_enable(PIC_KEYBOARD);

  sti();
  endless_loop();
}
