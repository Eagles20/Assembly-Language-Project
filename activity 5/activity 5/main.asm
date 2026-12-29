
;***********************************************************************
; Program    : Lab10_Act5_MainLoop_EB.asm
; Course     : Intro to Microprocessors and Assembly (CENG 3203/CSMC 2413)
; Lab        : Lab 10 - 7-Segment Display, Activity 5 (Main Loop)
; Author     : Eric Bikorimana
; Date       : 11/05/2026
; Target     : ATmega328PB Xplained Mini, 16 MHz clock, Microchip Studio
;
; Purpose    : Display a seconds counter (00-59, then wraps to 00)
;              using two multiplexed 7-segment displays.
;              Monitor the board button SW0 on PB7.
;
; Timing     : Timer1 operates in CTC mode with prescaler 256.
;
;              16,000,000 / 256 = 62,500 ticks per second
;              OCR1A = 62,500 - 1 = 62,499
;
;              This produces a 1-second timer interval at 16 MHz.
;              The OCF1A flag is polled in the main loop.
;
; Button     : SW0 on PB7 is active LOW (pressed = 0).
;              While pressed:
;                - Yellow user LED (PB5) turns ON.
;                - Decimal points of both displays turn ON.
;                - Seconds counter continues running.
;
; Hardware   : Segments A..G,DP -> PD0..PD7
;              Left display common cathode  -> 150 ohm -> PB0
;              Right display common cathode -> 150 ohm -> PB1
;              A digit is ON when its PB pin is driven LOW.
;
; Registers  : R16 = temporary register / PORTB value
;              R17 = ONES digit
;              R18 = TENS digit
;              R19 = decimal point mask
;              R20 = LED mask
;              R21 = digit input
;              R22 = segment pattern
;              R24:R25 = delay counter
;              Z = lookup table address
;***********************************************************************

.include "m328pbdef.inc"

;----------------------- Register names --------------------------------

.def    ONES          = R17         ; Seconds ones digit (0-9)
.def    TENS          = R18         ; Seconds tens digit (0-5)
.def    DPMASK        = R19         ; Decimal point mask
.def    LEDMASK       = R20         ; User LED mask

;----------------------- Constants -------------------------------------

.equ    BUTTON        = PB7         ; SW0 button (active LOW)
.equ    USERLED       = PB5         ; Yellow user LED (active HIGH)

.equ    T1_TOP        = 62499       ; Timer1 compare value for 1 second

.equ    DELAY_COUNT   = 20000       ; Approximately 5 ms at 16 MHz

.equ    SEG_DP        = 0b10000000  ; Decimal point (PD7)

; PORTB base value keeps the button pull-up enabled.

.equ    PB_BASE       = (1<<BUTTON)

.equ    TENS_ON       = PB_BASE | (1<<PB1)
                                    ; PB0=0 -> left display ON

.equ    ONES_ON       = PB_BASE | (1<<PB0)
                                    ; PB1=0 -> right display ON

.equ    BOTH_OFF      = PB_BASE | (1<<PB1) | (1<<PB0)
                                    ; Both displays OFF

; Segment bit masks: A=PD0 ... G=PD6
; Common cathode: 1 = segment ON, 0 = segment OFF

.equ    SEG_A         = 0b00000001
.equ    SEG_B         = 0b00000010
.equ    SEG_C         = 0b00000100
.equ    SEG_D         = 0b00001000
.equ    SEG_E         = 0b00010000
.equ    SEG_F         = 0b00100000
.equ    SEG_G         = 0b01000000

;----------------------- Reset vector ----------------------------------

.org    0x0000
        RJMP    RESET               ; Jump to initialization

; No interrupts are used. Leave the vector table area unused.

.org    0x0100

;----------------------- Initialization --------------------------------

RESET:

        ; Initialize stack pointer

        LDI     R16, HIGH(RAMEND)
        OUT     SPH, R16

        LDI     R16, LOW(RAMEND)
        OUT     SPL, R16

        ; Set initial output values before configuring output pins

        LDI     R16, BOTH_OFF
        OUT     PORTB, R16          ; Displays OFF, button pull-up ON

        LDI     R16, 0x00
        OUT     PORTD, R16          ; All segments OFF

        ; Configure Port D as output for segments

        LDI     R16, 0xFF
        OUT     DDRD, R16

        ; Configure PB0, PB1 and PB5 as outputs.
        ; PB7 remains an input for the button.

        LDI     R16, (1<<PB0)|(1<<PB1)|(1<<USERLED)
        OUT     DDRB, R16

        ;---------------- Timer1 initialization -----------------------

        ; Stop Timer1 before configuration

        LDI     R16, 0x00
        STS     TCCR1B, R16

        ; Clear Timer1 counter

        STS     TCNT1H, R16
        STS     TCNT1L, R16

        ; Set compare value to 62499

        LDI     R16, HIGH(T1_TOP)
        STS     OCR1AH, R16

        LDI     R16, LOW(T1_TOP)
        STS     OCR1AL, R16

        ; Configure Timer1 CTC mode
        ; WGM12 = 1, WGM11:WGM10 = 0

        LDI     R16, 0x00
        STS     TCCR1A, R16

        ; Clear any pending compare-match flag.
        ; Write 1 to OCF1A to clear it.

        LDI     R16, (1<<OCF1A)
        OUT     TIFR1, R16

        ; Start Timer1:
        ; CTC mode + prescaler 256

        LDI     R16, (1<<WGM12)|(1<<CS12)
        STS     TCCR1B, R16

        ; Initialize seconds counter to 00

        CLR     ONES
        CLR     TENS

;***********************************************************************
; Main loop
;
; Each pass:
;   1. Check the one-second Timer1 flag.
;   2. Read the button.
;   3. Display the tens digit for approximately 5 ms.
;   4. Display the ones digit for approximately 5 ms.
;
; Timer1 continues running while the displays are multiplexed.
;***********************************************************************

MAIN:

        ;---------------- 1. Check one-second timer -------------------

        SBIS    TIFR1, OCF1A        ; Skip next instruction if flag is set
        RJMP    NO_TICK             ; No new second yet

        ; Clear compare-match flag

        LDI     R16, (1<<OCF1A)
        OUT     TIFR1, R16

        ; Increment seconds counter

        RCALL   INC_SECONDS

NO_TICK:

        ;---------------- 2. Read the button ---------------------------

        CLR     DPMASK              ; Assume button is not pressed
        CLR     LEDMASK             ; LED initially OFF

        SBIC    PINB, BUTTON        ; Skip next if PB7 is LOW
        RJMP    SHOW                ; Not pressed -> continue

        ; Button is pressed

        LDI     DPMASK, SEG_DP      ; Turn ON decimal points
        LDI     LEDMASK, (1<<USERLED)
                                    ; Turn ON yellow user LED

        ;---------------- 3. Display tens digit ------------------------

SHOW:

        ; Turn OFF both displays before changing segments

        LDI     R16, BOTH_OFF
        OR      R16, LEDMASK        ; Preserve LED state
        OUT     PORTB, R16

        ; Load tens digit

        MOV     R21, TENS
        RCALL   DISPLAY_ON_7SEGMENT

        ; Turn ON left display

        LDI     R16, TENS_ON
        OR      R16, LEDMASK
        OUT     PORTB, R16

        RCALL   DELAY_5ms           ; Hold approximately 5 ms

        ;---------------- 4. Display ones digit -----------------------

        ; Turn OFF both displays

        LDI     R16, BOTH_OFF
        OR      R16, LEDMASK
        OUT     PORTB, R16

        ; Load ones digit

        MOV     R21, ONES
        RCALL   DISPLAY_ON_7SEGMENT

        ; Turn ON right display

        LDI     R16, ONES_ON
        OR      R16, LEDMASK
        OUT     PORTB, R16

        RCALL   DELAY_5ms           ; Hold approximately 5 ms

        RJMP    MAIN                ; Repeat continuously

;***********************************************************************
; Subroutine : INC_SECONDS
; Action     : Increment the two-digit seconds counter.
;
;              Ones digit: 0-9
;              Tens digit: 0-5
;
;              Sequence:
;              00, 01, 02, ... 58, 59, 00
;***********************************************************************

INC_SECONDS:

        INC     ONES                ; Increase ones digit

        CPI     ONES, 10            ; Has ones reached 10?
        BRNE    IS_DONE             ; No -> return

        CLR     ONES                ; Reset ones to 0

        INC     TENS                ; Increase tens digit

        CPI     TENS, 6             ; Has tens reached 6?
        BRNE    IS_DONE             ; No -> return

        CLR     TENS                ; Reset counter to 00

IS_DONE:

        RET                         ; Return to main loop

;***********************************************************************
; Subroutine : DISPLAY_ON_7SEGMENT
;
; Input      : R21 = digit (0-9)
;              DPMASK = 0x80 when button pressed, otherwise 0
;
; Output     : PORTD receives the segment pattern and decimal point.
;
; Method     : Use lookup table in program memory.
;              Z points to SEG_TABLE + digit.
;              LPM reads the corresponding segment pattern.
;***********************************************************************

DISPLAY_ON_7SEGMENT:

        PUSH    R22                 ; Save registers
        PUSH    ZL
        PUSH    ZH

        CPI     R21, 10             ; Check digit range
        BRSH    DS_BLANK            ; Invalid digit -> blank

        ; Load byte address of lookup table

        LDI     ZH, HIGH(SEG_TABLE<<1)
        LDI     ZL, LOW(SEG_TABLE<<1)

        ; Add digit index to table address

        CLR     R22
        ADD     ZL, R21
        ADC     ZH, R22

        ; Read segment pattern from program memory

        LPM     R22, Z

        RJMP    DS_OUT

DS_BLANK:

        CLR     R22                 ; Blank segment pattern

DS_OUT:

        OR      R22, DPMASK         ; Add decimal point if pressed

        OUT     PORTD, R22          ; Output segment pattern

        POP     ZH                  ; Restore registers
        POP     ZL
        POP     R22

        RET                         ; Return to caller

;***********************************************************************
; Subroutine : DELAY_5ms
;
; Purpose    : Generate approximately 5 ms delay at 16 MHz.
;
; Method     : SBIW = 2 cycles
;              BRNE = 2 cycles when branch is taken
;              BRNE = 1 cycle when branch is not taken
;
;              20000 iterations produce approximately 5 ms
;              for the loop, excluding subroutine overhead.
;
; Note       : This delay is only used for display multiplexing.
;              Timer1 is responsible for timekeeping.
;***********************************************************************

DELAY_5ms:

        PUSH    R24                 ; Save counter registers
        PUSH    R25

        LDI     R24, LOW(DELAY_COUNT)
        LDI     R25, HIGH(DELAY_COUNT)

D5_LP:

        SBIW    R25:R24, 1          ; Decrement 16-bit counter
        BRNE    D5_LP               ; Repeat until counter reaches zero

        POP     R25                 ; Restore registers
        POP     R24

        RET                         ; Return to caller

;***********************************************************************
; Lookup table: segment patterns for digits 0-9
;
; Common cathode:
;   1 = segment ON
;   0 = segment OFF
;
; Bit arrangement:
;   PD0 = A
;   PD1 = B
;   PD2 = C
;   PD3 = D
;   PD4 = E
;   PD5 = F
;   PD6 = G
;   PD7 = DP
;***********************************************************************

SEG_TABLE:

        .db SEG_A|SEG_B|SEG_C|SEG_D|SEG_E|SEG_F, SEG_B|SEG_C
        ; Digit 0                         Digit 1

        .db SEG_A|SEG_B|SEG_D|SEG_E|SEG_G, SEG_A|SEG_B|SEG_C|SEG_D|SEG_G
        ; Digit 2                         Digit 3

        .db SEG_B|SEG_C|SEG_F|SEG_G, SEG_A|SEG_C|SEG_D|SEG_F|SEG_G
        ; Digit 4                         Digit 5

        .db SEG_A|SEG_C|SEG_D|SEG_E|SEG_F|SEG_G, SEG_A|SEG_B|SEG_C
        ; Digit 6                         Digit 7

        .db SEG_A|SEG_B|SEG_C|SEG_D|SEG_E|SEG_F|SEG_G, SEG_A|SEG_B|SEG_C|SEG_D|SEG_F|SEG_G
        ; Digit 8                         Digit 9

;***********************************************************************
; End of Lab 10 - Activity 5
;***********************************************************************
