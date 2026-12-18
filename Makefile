NASM    = nasm
GCC     = gcc
LD      = ld
OBJCOPY = objcopy
QEMU    = qemu-system-i386

#                         ID PL
CODE_SELECTOR_KERNEL = 0b001000
DATA_SELECTOR_KERNEL = 0b010000
CODE_SELECTOR_USER   = 0b011011
DATA_SELECTOR_USER   = 0b100011

TEST = hello_world

SRC = src
TMP = .tmp

CFLAGS_COMMON = -I$(SRC) -std=c99 -m32 -ffreestanding -no-pie -fno-pie \
                -mno-sse -fno-stack-protector \
                -DCODE_SELECTOR_KERNEL=$(CODE_SELECTOR_KERNEL) -DDATA_SELECTOR_KERNEL=$(DATA_SELECTOR_KERNEL) \
				-DCODE_SELECTOR_USER=$(CODE_SELECTOR_USER)     -DDATA_SELECTOR_USER=$(DATA_SELECTOR_USER)
NASMFLAGS     = -f elf \
				-dCODE_SELECTOR_KERNEL=$(CODE_SELECTOR_KERNEL) -dDATA_SELECTOR_KERNEL=$(DATA_SELECTOR_KERNEL) \
				-dCODE_SELECTOR_USER=$(CODE_SELECTOR_USER)     -dDATA_SELECTOR_USER=$(DATA_SELECTOR_USER)
LDFLAGS       = -m elf_i386 -T link.ld

ifeq ($(MAKECMDGOALS),debug)
  CFLAGS    = $(CFLAGS_COMMON) -O0 -g -DDEBUG_MODE
  QEMUFLAGS = -cpu pentium2 -m 1g -fda boot.img -monitor stdio -device VGA -s -S
else
  CFLAGS    = $(CFLAGS_COMMON) -O2
  QEMUFLAGS = -cpu pentium2 -m 1g -fda boot.img -monitor stdio -device VGA
endif

HDRS     = $(wildcard $(SRC)/*.h)
C_SRCS   = $(wildcard $(SRC)/*.c) $(wildcard $(SRC)/tests/test_$(TEST).c)
ASM_SRCS = $(filter-out $(SRC)/boot.asm,$(wildcard $(SRC)/*.asm)) \
           $(wildcard $(SRC)/tests/test_$(TEST).asm)

C_OBJS   = $(patsubst $(SRC)/%.c,$(TMP)/%.o,$(C_SRCS))
ASM_OBJS = $(patsubst $(SRC)/%.asm,$(TMP)/asm/%.o,$(ASM_SRCS))

VBR_OBJ = $(TMP)/boot.o
OS_ELF  = $(TMP)/os.elf
OS_BIN  = $(TMP)/os.bin
IMAGE   = boot.img

all: $(IMAGE)

$(IMAGE): $(OS_BIN)
	dd if=/dev/zero of=$@ bs=512 count=2880
	dd if=$< of=$@ conv=notrunc

$(OS_BIN): $(OS_ELF)
	$(OBJCOPY) -I elf32-i386 -O binary $< $@

$(OS_ELF): $(VBR_OBJ) $(C_OBJS) $(ASM_OBJS) link.ld
	$(LD) $(LDFLAGS) $(VBR_OBJ) $(C_OBJS) $(ASM_OBJS) -o $@

$(VBR_OBJ): $(SRC)/boot.asm $(C_OBJS) $(ASM_OBJS)
	@mkdir -p $(TMP)
	$(NASM) $(NASMFLAGS) -dN=$$(cat $(C_OBJS) $(ASM_OBJS) | wc -c) $< -o $@

$(TMP)/%.o: $(SRC)/%.c $(HDRS)
	@mkdir -p $(@D)
	$(GCC) $(CFLAGS) -c $< -o $@

$(TMP)/asm/%.o: $(SRC)/%.asm
	@mkdir -p $(@D)
	$(NASM) $(NASMFLAGS) $< -o $@

test debug: $(IMAGE)
	$(QEMU) $(QEMUFLAGS)

clean:
	rm -f *.img
	rm -rf $(TMP)

.PHONY: all test debug clean
