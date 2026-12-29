
;***********************************************************************
; Program    : Lab10_Act1-4_EB.asm
; Course     : Intro to Microprocessors and Assembly (CENG 3203/CSMC 2413)
; Lab        : Lab 10 - 7-Segment Display, Activities 1 - 4
; Author     : Eric Bikorimana
; Date       : 11/05/2026
; Target     : ATmega328P Xplained Mini, 16 MHz clock, Microchip Studio
;
; Purpose    : Stand-alone program for Activities 1-4. One build option
;              (DEMO_MODE) selects which activity runs:
;                1 = Activity 1: static display of 7 (direct pattern)
;                2 = Activity 2: static display of 9 (direct pattern)
;                3 = Activity 3: static display using a lookup table
;                4 = Activity 4: scanning display of two digits
;
; Hardware   : Two HDSP-5303 (common CATHODE) displays.
;              Segments A..G,DP -> PD0..PD7 (both displays in parallel).
;              Left display common cathode  -> 150 ohm -> PB0
;              Right display common cathode -> 150 ohm -> PB1
;              A digit is ON when its PB pin is driven LOW.
;
; Registers  : R16 = temporary register / PORTB value
;              R20 = temporary register
;              R21 = digit to display (0-9)
;              R22 = segment pattern
;              R24:R25 = delay counter
;              Z = lookup table address
;***********************************************************************

.include "m328pdef.inc"                 ; register and port names

;----------------------- Build option ----------------------------------
.equ    DEMO_MODE     = 4               ; Choose 1, 2, 3 or 4
.equ    DIGIT_STATIC  = 5               ; Activity 3: digit to display
.equ    TENS_NUM      = 2               ; Activity 4: left digit
.equ    ONES_NUM      = 3               ; Activity 4: right digit

;----------------------- Constants -------------------------------------
.equ    LEFT_ON       = 0b00000010      ; PB0=0, PB1=1 -> left digit on
.equ    RIGHT_ON      = 0b00000001      ; PB0=1, PB1=0 -> right digit on
.equ    BOTH_OFF      = 0b00000011      ; PB0=1, PB1=1 -> both digits off

.equ    DELAY_COUNT   = 20000           ; about 5 ms at 16 MHz
                                        ; 4 cycles per pass (SBIW+BRNE)

; Segment bit masks: A=PD0 ... G=PD6, DP=PD7
; Common cathode: 1 = segment ON, 0 = segment OFF
.equ    SEG_A         = 0b00000001      ; segment A = PD0
.equ    SEG_B         = 0b00000010      ; segment B = PD1
.equ    SEG_C         = 0b00000100      ; segment C = PD2
.equ    SEG_D         = 0b00001000      ; segment D = PD3
.equ    SEG_E         = 0b00010000      ; segment E = PD4
.equ    SEG_F         = 0b00100000      ; segment F = PD5
.equ    SEG_G         = 0b01000000      ; segment G = PD6
.equ    SEG_DP        = 0b10000000      ; decimal point = PD7

;----------------------- Reset vector ----------------------------------
.org    0x0000                          ; reset vector address
        RJMP    RESET                   ; jump over the interrupt vectors

.org    0x0034                          ; first address after the vectors

;----------------------- Initialization --------------------------------
RESET:  LDI     R16, HIGH(RAMEND)       ; stack pointer high byte value
        OUT     SPH, R16                ; write stack pointer high byte
        LDI     R16, LOW(RAMEND)        ; stack pointer low byte value
        OUT     SPL, R16                ; write stack pointer low byte

        LDI     R16, BOTH_OFF           ; both digits off (PB0=PB1=1)
        OUT     PORTB, R16              ; set level BEFORE making outputs

        LDI     R20, 0x00               ; all segments off
        OUT     PORTD, R20              ; clear the segment port

        LDI     R20, 0xFF               ; 1 = output for all 8 pins
        OUT     DDRD, R20               ; PD0-PD7 are segment outputs

        LDI     R20, 0x03               ; bits 0 and 1 = outputs
        OUT     DDRB, R20               ; PB0, PB1 are digit selects

;----------------------- Activity selection ----------------------------
.if DEMO_MODE == 1

;--- Activity 1: Display 7 (segments A, B, C) --------------------------
        LDI     R20, 0b00000111         ; pattern for 7 = A + B + C
        OUT     PORTD, R20              ; send segment pattern
        LDI     R16, LEFT_ON            ; select the left display
        OUT     PORTB, R16              ; turn the left display on
HERE1:  RJMP    HERE1                   ; stay here forever

.endif

.if DEMO_MODE == 2

;--- Activity 2: Display 9 ---------------------------------------------
        LDI     R20, 0b01101111         ; pattern for 9 = A,B,C,D,F,G
        OUT     PORTD, R20              ; send segment pattern
        LDI     R16, LEFT_ON            ; select the left display
        OUT     PORTB, R16              ; turn the left display on
HERE2:  RJMP    HERE2                   ; stay here forever

.endif

.if DEMO_MODE == 3

;--- Activity 3: Display a digit using the lookup table ----------------
        LDI     R21, DIGIT_STATIC       ; digit number to show
        RCALL   DISPLAY_ON_7SEGMENT     ; look up pattern, write PORTD
        LDI     R16, LEFT_ON            ; select the left display
        OUT     PORTB, R16              ; turn the left display on
HERE3:  RJMP    HERE3                   ; stay here forever

.endif

.if DEMO_MODE == 4

;--- Activity 4: Multiplex two digits (default display = 23) -----------
SCAN:   LDI     R16, BOTH_OFF           ; both digits off first
        OUT     PORTB, R16              ; (prevents ghosting)

        LDI     R21, TENS_NUM           ; tens digit number
        RCALL   DISPLAY_ON_7SEGMENT     ; put its pattern on PORTD

        LDI     R16, LEFT_ON            ; select the left display
        OUT     PORTB, R16              ; turn the left digit on
        RCALL   DELAY_5ms               ; keep it on for about 5 ms

        LDI     R16, BOTH_OFF           ; both digits off again
        OUT     PORTB, R16              ; (prevents ghosting)

        LDI     R21, ONES_NUM           ; ones digit number
        RCALL   DISPLAY_ON_7SEGMENT     ; put its pattern on PORTD

        LDI     R16, RIGHT_ON           ; select the right display
        OUT     PORTB, R16              ; turn the right digit on
        RCALL   DELAY_5ms               ; keep it on for about 5 ms

        RJMP    SCAN                    ; repeat forever

.endif

;***********************************************************************
; Subroutine : DISPLAY_ON_7SEGMENT
; Input      : R21 = digit (0-9)
; Output     : PORTD receives the corresponding segment pattern
;              Invalid digits produce a blank display.
; Method     : Z points into the lookup table in program memory.
;              R21 is added to Z as the table index.
;***********************************************************************
DISPLAY_ON_7SEGMENT:
        PUSH    R22                     ; save R22 (pattern register)
        PUSH    ZL                      ; save Z low byte
        PUSH    ZH                      ; save Z high byte

        CPI     R21, 10                 ; is the digit 10 or more?
        BRSH    DS_BLANK                ; yes: invalid, show blank

        LDI     ZH, HIGH(SEG_TABLE<<1)  ; table byte address, high
        LDI     ZL, LOW(SEG_TABLE<<1)   ; table byte address, low

        CLR     R22                     ; R22 = 0 for the carry add
        ADD     ZL, R21                 ; Z = table address + digit
        ADC     ZH, R22                 ; add carry into high byte

        LPM     R22, Z                  ; read the pattern from flash
        RJMP    DS_OUT                  ; skip the blank code

DS_BLANK: CLR   R22                     ; all segments off

DS_OUT: OUT     PORTD, R22              ; write the pattern to segments

        POP     ZH                      ; restore Z high byte
        POP     ZL                      ; restore Z low byte
        POP     R22                     ; restore R22
        RET                             ; return to caller

;***********************************************************************
; Subroutine : DELAY_5ms
; Purpose    : Wait about 5 ms at 16 MHz.
; Method     : SBIW = 2 cycles, BRNE = 2 cycles when taken.
;              4 cycles x 20000 passes = 80000 cycles = 5 ms.
;***********************************************************************
DELAY_5ms:
        PUSH    R24                     ; save counter low byte
        PUSH    R25                     ; save counter high byte

        LDI     R24, LOW(DELAY_COUNT)   ; load counter low byte
        LDI     R25, HIGH(DELAY_COUNT)  ; load counter high byte

D5_LP:  SBIW    R25:R24, 1              ; count down by 1 (16-bit)
        BRNE    D5_LP                   ; repeat until the count is 0

        POP     R25                     ; restore counter high byte
        POP     R24                     ; restore counter low byte
        RET                             ; return to caller

;***********************************************************************
; Lookup table: segment patterns for digits 0-9
; Common cathode: 1 = ON, 0 = OFF
; PD0=A PD1=B PD2=C PD3=D PD4=E PD5=F PD6=G PD7=DP
;***********************************************************************
SEG_TABLE:
        .db SEG_A|SEG_B|SEG_C|SEG_D|SEG_E|SEG_F, SEG_B|SEG_C
        ; Digit 0                                 Digit 1

        .db SEG_A|SEG_B|SEG_D|SEG_E|SEG_G, SEG_A|SEG_B|SEG_C|SEG_D|SEG_G
        ; Digit 2                          Digit 3

        .db SEG_B|SEG_C|SEG_F|SEG_G, SEG_A|SEG_C|SEG_D|SEG_F|SEG_G
        ; Digit 4                    Digit 5

        .db SEG_A|SEG_C|SEG_D|SEG_E|SEG_F|SEG_G, SEG_A|SEG_B|SEG_C
        ; Digit 6                                 Digit 7  (A+B+C)

        .db SEG_A|SEG_B|SEG_C|SEG_D|SEG_E|SEG_F|SEG_G, SEG_A|SEG_B|SEG_C|SEG_D|SEG_F|SEG_G
        ; Digit 8                                       Digit 9

