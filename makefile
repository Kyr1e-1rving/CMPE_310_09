# Makefile for she_scroll.s (8086 GAS code, 8255 "SHE" scroller)
#
#   make          assemble she_scroll.s -> she_scroll.o
#   make disasm   disassemble the object file as 8086 code
#   make clean    remove build output

AS      = as
OBJDUMP = objdump
SRC     = she_scroll.s
OBJ     = she_scroll.o

# --32 selects the 32-bit object format; the source itself uses .code16
# so the generated instructions are 16-bit 8086 real-mode code.
ASFLAGS = --32

.PHONY: all disasm clean

all: $(OBJ)

$(OBJ): $(SRC)
	$(AS) $(ASFLAGS) $< -o $@

disasm: $(OBJ)
	$(OBJDUMP) -d -mi8086 $<

clean:
	rm -f $(OBJ)
