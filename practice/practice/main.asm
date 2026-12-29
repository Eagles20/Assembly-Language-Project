;***********************************************************************
;* Title:         Clock Project
;* Author:        Eric Bikorimana
;* Created:       11/24/2026
;* Last Modified: 11/24/2026
;* Purpose:       Display a resettable 12-hour clock using four
;*                seven-segment displays and AVR interrupts.
;*                - Decimal point on the hour-tens digit = PM
;*                - Decimal point on the hour-ones digit blinks at 1 Hz
;*                - Leading zero of the hour is blanked
;*
;* Project name:  Clock Project
;* Filename:      Clock_Main.asm
;*
;* Assumptions:   System clock = 16 MHz (CKDIV8 fuse not programmed)
;*                Displays are common cathode, digit select is active LOW
;*                Segments A-G, DP on PD0-PD7, digit selects on PB0-PB3
;*                Reset button on PB7 (active LOW, internal pull-up)
;***********************************************************************

        .INCLUDE "m328pbdef.inc"          ; Include ATmega328PB register definitions

;-----------------------------------------------------------------------
; CONSTANTS
;-----------------------------------------------------------------------
        .EQU DIGIT_OFF     = 0x8F         ; PB0-PB3 high = all digits off, PB7 high = pull-up stays on
        .EQU DIGIT_PINS    = 0x0F         ; PB0-PB3 are outputs, PB7 is an input
        .EQU TIMER_VALUE   = 249          ; Timer1 compare value: 16 MHz / 64 / 250 = 1 ms
        .EQU MS_HIGH_1S    = 3            ; High byte of 1000 (0x03E8)
        .EQU MS_LOW_1S     = 232          ; Low byte of 1000 (0x03E8)
        .EQU SEC_PER_MIN   = 60           ; Seconds in one minute
        .EQU MIN_ONES_MAX  = 10           ; Minute ones digit rolls over at 10
        .EQU MIN_TENS_MAX  = 6            ; Minute tens digit rolls over at 6
        .EQU BLANK_INDEX   = 10           ; Look-up table index of the blank pattern
        .EQU DP_BIT        = 0x80         ; Decimal point segment bit on PORTD
        .EQU NUM_DIGITS    = 4            ; Number of multiplexed displays

;-----------------------------------------------------------------------
; SRAM VARIABLES
;-----------------------------------------------------------------------
        .DSEG                             ; Begin data memory section
        .ORG SRAM_START                  ; Start at the beginning of SRAM

MS_LOW:       .BYTE 1                    ; Low byte of the millisecond counter
MS_HIGH:      .BYTE 1                    ; High byte of the millisecond counter
SECONDS:      .BYTE 1                    ; Current seconds (0-59)
HOUR_TENS:    .BYTE 1                    ; Tens digit of the hour
HOUR_ONES:    .BYTE 1                    ; Ones digit of the hour
MIN_TENS:     .BYTE 1                    ; Tens digit of the minute
MIN_ONES:     .BYTE 1                    ; Ones digit of the minute
PM_FLAG:      .BYTE 1                    ; 0 = AM, 1 = PM
SCAN_INDEX:   .BYTE 1                    ; Digit currently being displayed (0-3)

;-----------------------------------------------------------------------
; PROGRAM CODE AND INTERRUPT VECTORS
;-----------------------------------------------------------------------
        .CSEG                             ; Begin program memory section

        .ORG 0x0000                      ; Reset vector
        RJMP MAIN                        ; Jump to the main program after reset

        .ORG 0x0006                      ; Pin Change Interrupt 0 vector
        JMP PCINT0_ISR                   ; Jump to the button interrupt service routine

        .ORG 0x0016                      ; Timer1 Compare Match A vector
        JMP TIMER1_COMPA_ISR             ; Jump to the Timer1 interrupt service routine

        .ORG 0x0100                      ; Main program starts after the vector table

;***********************************************************************
; MAIN PROGRAM
;***********************************************************************
MAIN:
        LDI R16, HIGH(RAMEND)            ; High byte of the last RAM address
        OUT SPH, R16                     ; Initialize stack pointer high byte
        LDI R16, LOW(RAMEND)             ; Low byte of the last RAM address
        OUT SPL, R16                     ; Initialize stack pointer low byte

        CLR R1                           ; Keep R1 equal to zero for calculations

;-----------------------------------------------------------------------
; INITIALIZE DISPLAY PORTS AND BUTTON PIN
;-----------------------------------------------------------------------
        LDI R16, 0xFF                    ; All eight bits set
        OUT DDRD, R16                    ; PORTD outputs for segments A-G and DP

        LDI R16, DIGIT_PINS              ; Digit-select bits PB0-PB3
        OUT DDRB, R16                    ; PB0-PB3 outputs, PB7 stays an input

        LDI R16, DIGIT_OFF               ; All digits off, PB7 pull-up on
        OUT PORTB, R16                   ; Apply before the first scan so PB7 never floats

;-----------------------------------------------------------------------
; INITIALIZE CLOCK TO 12:00 AM
;-----------------------------------------------------------------------
        CLR R16                          ; Load zero into R16
        STS MS_LOW, R16                  ; Clear millisecond counter low byte
        STS MS_HIGH, R16                 ; Clear millisecond counter high byte
        STS SECONDS, R16                 ; Seconds = 0
        STS MIN_TENS, R16                ; Minute tens = 0
        STS MIN_ONES, R16                ; Minute ones = 0
        STS PM_FLAG, R16                 ; AM
        STS SCAN_INDEX, R16              ; Start scanning at the first digit

        LDI R16, 1                       ; Tens digit of hour 12
        STS HOUR_TENS, R16               ; Hour tens = 1

        LDI R16, 2                       ; Ones digit of hour 12
        STS HOUR_ONES, R16               ; Hour ones = 2

;-----------------------------------------------------------------------
; CONFIGURE TIMER1 FOR A 1 ms COMPARE MATCH INTERRUPT
;-----------------------------------------------------------------------
        LDI R16, 0x00                    ; Load zero into R16
        STS TCCR1A, R16                  ; Clear Timer1 Control Register A
        STS TCCR1B, R16                  ; Stop Timer1 and clear its settings

        STS TCNT1H, R16                  ; Clear Timer1 counter high byte
        STS TCNT1L, R16                  ; Clear Timer1 counter low byte

        LDI R16, HIGH(TIMER_VALUE)       ; High byte of the compare value
        STS OCR1AH, R16                  ; Write OCR1A high byte first

        LDI R16, LOW(TIMER_VALUE)        ; Low byte of the compare value
        STS OCR1AL, R16                  ; Write OCR1A low byte

        LDI R16, (1<<OCF1A)              ; Compare Match A flag bit
        OUT TIFR1, R16                   ; Clear any pending flag (write 1 to clear)

        LDI R16, (1<<OCIE1A)             ; Compare Match A interrupt enable bit
        STS TIMSK1, R16                  ; Enable Timer1 Compare Match A interrupt

        LDI R16, (1<<WGM12)|(1<<CS11)|(1<<CS10) ; CTC mode, prescaler 64
        STS TCCR1B, R16                  ; Start Timer1

;-----------------------------------------------------------------------
; CONFIGURE PB7 FOR PIN CHANGE INTERRUPT
;-----------------------------------------------------------------------
        CBI DDRB, 7                      ; Make sure PB7 is an input

        LDI R16, (1<<PCINT7)             ; Select PB7 for pin change
        STS PCMSK0, R16                  ; Enable PB7 in Pin Change Mask Register 0

        LDI R16, (1<<PCIF0)              ; Pin Change Interrupt Flag 0
        OUT PCIFR, R16                   ; Clear any previous flag

        LDI R16, (1<<PCIE0)              ; Pin Change Interrupt Enable 0
        STS PCICR, R16                   ; Enable Pin Change Interrupt group 0

        SEI                              ; Enable global interrupts

;-----------------------------------------------------------------------
; MAIN LOOP
;-----------------------------------------------------------------------
MAIN_LOOP:
        RJMP MAIN_LOOP                   ; Interrupts do all the work

;***********************************************************************
; TIMER1 COMPARE MATCH A INTERRUPT SERVICE ROUTINE
; Runs every 1 ms.
; Scans the four displays and counts clock time.
;***********************************************************************
TIMER1_COMPA_ISR:
        PUSH R16                         ; Save R16
        IN R16, SREG                     ; Read the status register
        PUSH R16                         ; Save the status register

        PUSH R17                         ; Save R17
        PUSH R18                         ; Save R18
        PUSH R19                         ; Save R19
        PUSH R20                         ; Save R20
        PUSH R21                         ; Save R21
        PUSH ZL                          ; Save ZL
        PUSH ZH                          ; Save ZH

;-----------------------------------------------------------------------
; SELECT THE DIGIT TO DISPLAY
;-----------------------------------------------------------------------
        LDS R16, SCAN_INDEX              ; Load the current digit index

        CPI R16, 0                       ; First digit?
        BREQ SHOW_HOUR_TENS              ; Yes, show hour tens

        CPI R16, 1                       ; Second digit?
        BREQ SHOW_HOUR_ONES              ; Yes, show hour ones

        CPI R16, 2                       ; Third digit?
        BREQ SHOW_MIN_TENS               ; Yes, show minute tens

        LDS R21, MIN_ONES                ; Otherwise show minute ones
        RJMP DISPLAY_DIGIT               ; Go to the look-up section

SHOW_HOUR_TENS:
        LDS R21, HOUR_TENS               ; Load the hour tens digit
        TST R21                          ; Is it zero?
        BRNE DISPLAY_DIGIT               ; No, display it normally
        LDI R21, BLANK_INDEX             ; Yes, blank the leading zero
        RJMP DISPLAY_DIGIT               ; Go to the look-up section

SHOW_HOUR_ONES:
        LDS R21, HOUR_ONES               ; Load the hour ones digit
        RJMP DISPLAY_DIGIT               ; Go to the look-up section

SHOW_MIN_TENS:
        LDS R21, MIN_TENS                ; Load the minute tens digit

;-----------------------------------------------------------------------
; LOOK UP THE SEGMENT PATTERN
;-----------------------------------------------------------------------
DISPLAY_DIGIT:
        LDI ZL, LOW(SEG_TABLE*2)         ; Low byte of the table address
        LDI ZH, HIGH(SEG_TABLE*2)        ; High byte of the table address

        ADD ZL, R21                      ; Add the digit value (table index)
        ADC ZH, R1                       ; Add carry to the high byte

        LPM R20, Z                       ; Read the segment pattern

;-----------------------------------------------------------------------
; DECIMAL POINTS
;   Digit 0 (hour tens) : ON when PM
;   Digit 1 (hour ones) : blinks at 1 Hz (ON during odd seconds)
;-----------------------------------------------------------------------
        LDS R18, SCAN_INDEX              ; Load the current digit index

        CPI R18, 0                       ; Hour tens digit?
        BRNE CHECK_BLINK                 ; No, check the blink digit

        LDS R19, PM_FLAG                 ; Load AM/PM flag
        TST R19                          ; Is it AM (zero)?
        BREQ CHECK_BLINK                 ; Yes, no PM dot
        ORI R20, DP_BIT                  ; PM: turn on the decimal point

CHECK_BLINK:
        CPI R18, 1                       ; Hour ones digit?
        BRNE DISPLAY_OUTPUT              ; No, nothing more to add

        LDS R19, SECONDS                 ; Load the seconds value
        SBRC R19, 0                      ; Skip next line if seconds bit 0 is clear
        ORI R20, DP_BIT                  ; Odd second: decimal point on

DISPLAY_OUTPUT:
        LDI R16, DIGIT_OFF               ; All digits off (PB7 pull-up kept on)
        OUT PORTB, R16                   ; Blank the display before changing segments

        OUT PORTD, R20                   ; Send the segment pattern

;-----------------------------------------------------------------------
; ENABLE THE SELECTED DIGIT
;-----------------------------------------------------------------------
        LDS R16, SCAN_INDEX              ; Load the current digit index

        LDI R17, DIGIT_OFF               ; Start with all digits off

        CPI R16, 0                       ; Digit 0?
        BREQ SELECT_DIGIT0               ; Yes

        CPI R16, 1                       ; Digit 1?
        BREQ SELECT_DIGIT1               ; Yes

        CPI R16, 2                       ; Digit 2?
        BREQ SELECT_DIGIT2               ; Yes

        CBR R17, (1<<3)                  ; Clear PB3 to select the fourth digit
        RJMP ENABLE_DIGIT                ; Enable it

SELECT_DIGIT0:
        CBR R17, (1<<0)                  ; Clear PB0 to select the first digit
        RJMP ENABLE_DIGIT                ; Enable it

SELECT_DIGIT1:
        CBR R17, (1<<1)                  ; Clear PB1 to select the second digit
        RJMP ENABLE_DIGIT                ; Enable it

SELECT_DIGIT2:
        CBR R17, (1<<2)                  ; Clear PB2 to select the third digit

ENABLE_DIGIT:
        OUT PORTB, R17                   ; Activate the selected digit

;-----------------------------------------------------------------------
; MOVE TO THE NEXT DISPLAY
;-----------------------------------------------------------------------
        LDS R16, SCAN_INDEX              ; Load the current index
        INC R16                          ; Next index
        CPI R16, NUM_DIGITS              ; All digits scanned?
        BRLO SAVE_SCAN_INDEX             ; No, save the new index

        CLR R16                          ; Wrap back to zero

SAVE_SCAN_INDEX:
        STS SCAN_INDEX, R16              ; Save the next index

;***********************************************************************
; COUNT 1 MILLISECOND
;***********************************************************************
        LDS R18, MS_LOW                  ; Load millisecond counter low byte
        INC R18                          ; Increment it
        STS MS_LOW, R18                  ; Save it (STS does not change flags)

        BRNE CHECK_ONE_SECOND            ; No overflow, check for one second

        LDS R18, MS_HIGH                 ; Load high byte
        INC R18                          ; Carry into the high byte
        STS MS_HIGH, R18                 ; Save it

CHECK_ONE_SECOND:
        LDS R18, MS_HIGH                 ; Load high byte
        CPI R18, MS_HIGH_1S              ; Reached the high byte of 1000?
        BREQ CHECK_LOW_BYTE              ; Yes, check the low byte
        RJMP TIMER_ISR_DONE              ; No, finish

CHECK_LOW_BYTE:
        LDS R18, MS_LOW                  ; Load low byte
        CPI R18, MS_LOW_1S               ; Reached the low byte of 1000?
        BREQ ONE_SECOND_PASSED           ; Yes, one second has passed
        RJMP TIMER_ISR_DONE              ; No, finish

;-----------------------------------------------------------------------
; ONE SECOND HAS PASSED
;-----------------------------------------------------------------------
ONE_SECOND_PASSED:
        CLR R18                          ; Zero
        STS MS_LOW, R18                  ; Reset millisecond low byte
        STS MS_HIGH, R18                 ; Reset millisecond high byte

        LDS R18, SECONDS                 ; Load seconds
        INC R18                          ; Add one second
        CPI R18, SEC_PER_MIN             ; Reached 60?
        BRLO SAVE_SECONDS                ; No, save and finish

        CLR R18                          ; Seconds back to zero
        STS SECONDS, R18                 ; Save it

        RJMP INCREMENT_MINUTE            ; Carry into the minutes

SAVE_SECONDS:
        STS SECONDS, R18                 ; Save updated seconds
        RJMP TIMER_ISR_DONE              ; Finish

;***********************************************************************
; INCREMENT MINUTES
;***********************************************************************
INCREMENT_MINUTE:
        LDS R18, MIN_ONES                ; Load minute ones
        INC R18                          ; Add one
        CPI R18, MIN_ONES_MAX            ; Reached 10?
        BRLO SAVE_MIN_ONES               ; No, save

        CLR R18                          ; Minute ones back to zero
        STS MIN_ONES, R18                ; Save it

        LDS R18, MIN_TENS                ; Load minute tens
        INC R18                          ; Add one
        CPI R18, MIN_TENS_MAX            ; Reached 6?
        BRLO SAVE_MIN_TENS               ; No, save

        CLR R18                          ; Minute tens back to zero
        STS MIN_TENS, R18                ; Save it

        RJMP INCREMENT_HOUR              ; Carry into the hours

SAVE_MIN_ONES:
        STS MIN_ONES, R18                ; Save minute ones
        RJMP TIMER_ISR_DONE              ; Finish

SAVE_MIN_TENS:
        STS MIN_TENS, R18                ; Save minute tens
        RJMP TIMER_ISR_DONE              ; Finish

;***********************************************************************
; INCREMENT HOURS
;***********************************************************************
INCREMENT_HOUR:
        LDS R18, HOUR_TENS               ; Load hour tens
        LDS R19, HOUR_ONES               ; Load hour ones

;-----------------------------------------------------------------------
; IF CURRENT TIME IS 12, CHANGE TO 01 (no AM/PM change)
;-----------------------------------------------------------------------
        CPI R18, 1                       ; Hour tens = 1?
        BRNE NORMAL_HOUR_INCREMENT       ; No, normal increment

        CPI R19, 2                       ; Hour ones = 2?
        BRNE NORMAL_HOUR_INCREMENT       ; No, normal increment

        CLR R18                          ; New hour tens = 0
        STS HOUR_TENS, R18               ; Save it

        LDI R18, 1                       ; New hour ones = 1
        STS HOUR_ONES, R18               ; Save it

        RJMP TIMER_ISR_DONE              ; Finish

;-----------------------------------------------------------------------
; OTHERWISE INCREASE THE HOUR
;-----------------------------------------------------------------------
NORMAL_HOUR_INCREMENT:
        CPI R18, 1                       ; Hour tens = 1?
        BRNE INCREMENT_HOUR_ONES         ; No, just increment ones

        CPI R19, 1                       ; Hour = 11?
        BRNE INCREMENT_HOUR_ONES         ; No, just increment ones

;-----------------------------------------------------------------------
; 11 BECOMES 12: TOGGLE AM/PM
;-----------------------------------------------------------------------
        LDI R18, 1                       ; Hour tens = 1
        STS HOUR_TENS, R18               ; Save it

        LDI R18, 2                       ; Hour ones = 2
        STS HOUR_ONES, R18               ; Save it

        LDS R18, PM_FLAG                 ; Load AM/PM flag
        LDI R19, 1                       ; Toggle mask
        EOR R18, R19                     ; Flip AM/PM
        STS PM_FLAG, R18                 ; Save it

        RJMP TIMER_ISR_DONE              ; Finish

INCREMENT_HOUR_ONES:
        INC R19                          ; Add one to the hour ones digit
        CPI R19, 10                      ; Reached 10?
        BRLO SAVE_HOUR_ONES              ; No, save

        CLR R19                          ; Hour ones back to zero (9 -> 10)
        STS HOUR_ONES, R19               ; Save it

        LDI R18, 1                       ; Hour tens = 1
        STS HOUR_TENS, R18               ; Save it

        RJMP TIMER_ISR_DONE              ; Finish

SAVE_HOUR_ONES:
        STS HOUR_ONES, R19               ; Save updated hour ones

;-----------------------------------------------------------------------
; RESTORE REGISTERS AND RETURN FROM INTERRUPT
;-----------------------------------------------------------------------
TIMER_ISR_DONE:
        POP ZH                           ; Restore ZH
        POP ZL                           ; Restore ZL
        POP R21                          ; Restore R21
        POP R20                          ; Restore R20
        POP R19                          ; Restore R19
        POP R18                          ; Restore R18
        POP R17                          ; Restore R17

        POP R16                          ; Restore saved status register value
        OUT SREG, R16                    ; Restore status flags

        POP R16                          ; Restore original R16
        RETI                             ; Return from interrupt

;***********************************************************************
; PIN CHANGE INTERRUPT - RESET CLOCK TO 12:00 AM
; Button connected to PB7 (active LOW, internal pull-up).
;***********************************************************************
PCINT0_ISR:
        PUSH R16                         ; Save R16
        IN R16, SREG                     ; Read the status register
        PUSH R16                         ; Save the status register

        SBIS PINB, 7                     ; Skip next line if PB7 is HIGH (button released)
        RJMP RESET_CLOCK                 ; PB7 LOW: button pressed, reset the clock

        RJMP BUTTON_ISR_DONE             ; PB7 HIGH: ignore the release edge

RESET_CLOCK:
        CLR R16                          ; Zero
        STS MS_LOW, R16                  ; Reset millisecond low byte
        STS MS_HIGH, R16                 ; Reset millisecond high byte
        STS SECONDS, R16                 ; Seconds = 0
        STS MIN_TENS, R16                ; Minute tens = 0
        STS MIN_ONES, R16                ; Minute ones = 0
        STS PM_FLAG, R16                 ; AM

        LDI R16, 1                       ; Hour tens digit
        STS HOUR_TENS, R16               ; Hour tens = 1

        LDI R16, 2                       ; Hour ones digit
        STS HOUR_ONES, R16               ; Hour ones = 2

BUTTON_ISR_DONE:
        POP R16                          ; Restore saved status register value
        OUT SREG, R16                    ; Restore status flags
        POP R16                          ; Restore original R16
        RETI                             ; Return from interrupt

;***********************************************************************
; LOOK-UP TABLE
; Common cathode: 1 = segment ON
; Bit order: DP G F E D C B A
; Index 10 = blank (used for the hour leading zero)
; 11 entries + 1 pad byte = 12 bytes (even, so no assembler padding warning)
;***********************************************************************
SEG_TABLE:
        .DB 0x3F, 0x06                   ; 0 and 1
        .DB 0x5B, 0x4F                   ; 2 and 3
        .DB 0x66, 0x6D                   ; 4 and 5
        .DB 0x7D, 0x07                   ; 6 and 7
        .DB 0x7F, 0x6F                   ; 8 and 9
        .DB 0x00, 0x00                   ; Blank (index 10) and pad byte