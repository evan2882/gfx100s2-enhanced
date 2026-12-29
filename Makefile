CLANG ?= clang
AARCH64_LINKER ?= ld.lld
TARGET_FLAGS = --target=aarch64-none-elf
CFLAGS = -Oz -ffreestanding -fno-stack-protector -fno-unwind-tables \
         -mgeneral-regs-only -fno-jump-tables -fno-asynchronous-unwind-tables \
         -Wall -Wextra -Werror

.PHONY: all clean
all: build/uhd50.elf

build:
	mkdir -p $@

build/control.o: src/control.c | build
	$(CLANG) $(TARGET_FLAGS) $(CFLAGS) -c $< -o $@

build/dispatch.o: src/dispatch.S | build
	$(CLANG) $(TARGET_FLAGS) $(CFLAGS) -c $< -o $@

build/uhd50.elf: build/dispatch.o build/control.o src/layout.ld
	$(AARCH64_LINKER) -flavor gnu -z max-page-size=4096 -T src/layout.ld \
		build/dispatch.o build/control.o -o $@

clean:
	rm -f build/control.o build/dispatch.o build/uhd50.elf
