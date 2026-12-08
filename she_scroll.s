=

        .code16                 # 8086 real-mode (16-bit) code

#---------------------------- constants ------------------------------
        .equ PORTA,  0x640      # Port A : digit select (active low)
        .equ PORTB,  0x641      # Port B : segment data (active high)
        .equ PORTC,  0x642      # Port C : unused
        .equ CMD,    0x643      # 8255 command (control) register

        # Segment patterns, bit layout  X g f e d c b a  (Table B)
        .equ PAT_S,  0x6D       # 0110 1101 : a c d f g   -> 'S'
        .equ PAT_H,  0x76       # 0111 0110 : b c e f g   -> 'H'
        .equ PAT_E,  0x79       # 0111 1001 : a d e f g   -> 'E'
        .equ SEG_OFF, 0x00      # no segments lit (blank digit)

        .equ DIG_OFF, 0xFF      # Port A all 1s = every PNP off = all digits dark

        # SI travels from -1 (word fully off the right edge) to 10
        # (word fully off the left edge, E would be at dig-8) and back.
        .equ FIRST_POS, -1
        .equ LAST_POS,  10

        .equ REFRESH,     50    # scans per position: 50 x 8 ms = 0.4 s per step
        .equ DIGIT_DELAY, 295   # ~1 ms per digit on a 5 MHz 8086
                                # (LOOP = 17 clocks: 295 x 17 = 5015 clocks)

        .text
        .globl start
start:
#------------------------ 1. program the 8255 ------------------------
# Command byte 1000 0000b = 0x80
#   bit 7   = 1  : mode-set command (not a port-C bit set/reset)
#   bit 6-5 = 00 : group A in mode 0 (basic I/O, no handshaking)
#   bit 4   = 0  : port A is an OUTPUT  (digit select)
#   bit 3   = 0  : port C upper (PC7-PC4) output (unused)
#   bit 2   = 0  : group B in mode 0 (basic I/O)
#   bit 1   = 0  : port B is an OUTPUT  (segment data)
#   bit 0   = 0  : port C lower (PC3-PC0) output (unused)
        mov  $0b10000000, %al   # command byte 0x80
        mov  $CMD, %dx          # 0x643 = 8255 command register
        out  %al, %dx           # program the 8255

        mov  $DIG_OFF, %al      # start with every digit turned off
        mov  $PORTA, %dx
        out  %al, %dx

        mov  $FIRST_POS, %si    # 'S' starts just off the right edge
        mov  $1, %bp            # first move is to the left (+1)

#------------------- 2. show "SHE" at position SI --------------------
frame:
        mov  $REFRESH, %di      # number of scans to show this position

scan:                           # one scan = light dig-0 ... dig-7 once
        xor  %cx, %cx           # CX = 0 -> start with dig-0

digit:
#--- 2a. pick the letter for digit CX: index = SI - CX
#        0 -> 'S', 1 -> 'H', 2 -> 'E', anything else -> blank
        mov  %si, %ax
        sub  %cx, %ax           # AX = SI - CX
        mov  $SEG_OFF, %bl      # default: blank digit
        cmp  $0, %ax
        jne  1f
        mov  $PAT_S, %bl        # this digit shows 'S'
        jmp  show
1:      cmp  $1, %ax
        jne  2f
        mov  $PAT_H, %bl        # this digit shows 'H'
        jmp  show
2:      cmp  $2, %ax
        jne  show
        mov  $PAT_E, %bl        # this digit shows 'E'

show:
#--- 2b. turn every digit off first so the new segment data does not
#        flash on the digit that was lit last (prevents ghosting)
        mov  $DIG_OFF, %al      # 1111 1111 -> all PNP drivers off
        mov  $PORTA, %dx
        out  %al, %dx

#--- 2c. send the segment pattern to Port B
        mov  %bl, %al           # AL = pattern (bit 7 = 0, PB7 is NC)
        mov  $PORTB, %dx
        out  %al, %dx

#--- 2d. enable only digit CX through Port A (active low)
        mov  $1, %al            # 0000 0001
        shl  %cl, %al           # move the 1 to bit CL (e.g. CL=5 -> 0010 0000)
        not  %al                # invert -> only bit CL is 0 (1101 1111)
        mov  $PORTA, %dx
        out  %al, %dx           # that digit's PNP turns on, digit lights

#--- 2e. keep the digit lit for about 1 ms
        push %cx                # save digit number
        mov  $DIGIT_DELAY, %cx
3:      loop 3b                 # CX = delay count, loop until 0
        pop  %cx                # restore digit number

#--- 2f. next digit, then next scan
        inc  %cx
        cmp  $8, %cx
        jb   digit              # digits 0-7 done?
        dec  %di
        jnz  scan               # repeat scan REFRESH times

#--------------------- 3. move the word one digit --------------------
        add  %bp, %si           # SI = SI + 1 (left) or SI - 1 (right)
        cmp  $LAST_POS, %si
        je   reverse            # word has left the display on the left
        cmp  $FIRST_POS, %si
        jne  frame              # still inside the range: keep going
reverse:
        neg  %bp                # +1 <-> -1 : change direction
        jmp  frame              # run forever
