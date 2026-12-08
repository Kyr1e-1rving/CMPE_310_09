# CMPE_310_09

as --32 she_scroll.s -o she_scroll.o
ld -m elf_i386 -Ttext=0 -e start -o she_scroll.elf she_scroll.o
objcopy -O binary she_scroll.elf she_scroll.bin
