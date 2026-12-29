
;***********************************************************************
;* Title:         Lab10_Program 
;* Author:        Eric Bikorimana
;* Created:       11/09/2026
;* Last Modified: 11/13/2026
;* Purpose:       Seven-segment display stand-alone program. Each activity
;*                contains its own code. Set ACTIVITY below to 1, 2, 3, or 4,
;*                then build and run it on the board.
;*               
;* Project name:  Lab10 7 segment
;* Filename:      Lab10 main.asm
;*
;***********************************************************************

        .INCLUDE "m328pbdef.inc"          

;-----------------------------------------------------------------------
; Constants
;-----------------------------------------------------------------------
        .EQU    ACTIVITY = 4          ; Select Activity 1, 2, 3 or 4
        .EQU    TEST_VALUE = 5            ; Number shown in Activity 3
        .EQU    DELAY_CNT = 39983         ; Delay loop count for about 10 ms at 16 MHz

        .CSEG                             ; Start of the program code section
        .ORG    0x0000                    ; Reset vector is at address zero
        RJMP    START                     ; Jump to the start of the program

;***********************************************************************
; INITIALIZATION
;***********************************************************************
START:                                    ; Beginning of the program
        LDI     R16, HIGH(RAMEND)         ; Load the high byte of the last RAM address
        OUT     SPH, R16                  ; Set the high byte of the stack pointer
        LDI     R16, LOW(RAMEND)          ; Load the low byte of the last RAM address
        OUT     SPL, R16                  ; Set the low byte of the stack pointer
        CLR     R1                        ; Keep R1 = 0 for the table lookup

        CPI     R16, 0                    ; Keep the activity selection below

        RJMP    ACTIVITY4               ; Select Activity 

;***********************************************************************
; ACTIVITY 1 - SHOW THE NUMBER 7
;***********************************************************************
ACTIVITY1:
        LDI     R20, 0xFF                 ; Set all eight PORTD pins as outputs
        OUT     DDRD, R20                 ; PORTD drives the seven-segment display
        LDI     R20, 0b00000111           ; Segments A, B and C make the number 7
        OUT     PORTD, R20                ; Send the pattern to the display
HERE1:  RJMP    HERE1                    ; Stay here forever, keeping 7 displayed

;***********************************************************************
; ACTIVITY 2 - SHOW THE NUMBER 9
;***********************************************************************
ACTIVITY2:
        LDI     R20, 0xFF                ; Set all eight PORTD pins as outputs
        OUT     DDRD, R20                ; PORTD drives the seven-segment display
        LDI     R20, 0b01101111          ; Segments A, B, C, D, F and G make 9
        OUT     PORTD, R20               ; Send the pattern to the display
HERE2:  RJMP    HERE2                    ; Stay here forever, keeping 9 displayed

;***********************************************************************
; ACTIVITY 3 - SHOW A NUMBER USING THE LOOK-UP TABLE
;***********************************************************************
ACTIVITY3:
        LDI     R20, 0xFF                 ; Set all eight PORTD pins as outputs
        OUT     DDRD, R20                 ; PORTD drives the seven-segment display
        LDI     R21, TEST_VALUE           ; Put the number to display into R21
        CALL    DISPLAY_ON_7SEGMENT       ; Look up the pattern and send it to PORTD
HERE3:  RJMP    HERE3                     ; Stay here forever, keeping the number displayed

;***********************************************************************
; ACTIVITY 4 - SHOW 23 BY SCANNING TWO DISPLAYS
;***********************************************************************
ACTIVITY4:
        LDI     R20, 0xFF                 ; Set all eight PORTD pins as outputs
        OUT     DDRD, R20                 ; PORTD drives both seven-segment displays
        LDI     R20, 0x03                 ; Set PB0 and PB1 as outputs
        OUT     DDRB, R20                 ; PORTB selects which display is on
        OUT     PORTB, R20                ; Turn both displays off initially

L1:     LDI     R16, 0x03                 ; Turn both displays off
        OUT     PORTB, R16                ; Disable both displays
        LDI     R21, 2                    ; Load the left digit, 2, into R21
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 2 to PORTD
        LDI     R16, 0x01                 ; PB1 = 1 and PB0 = 0
        OUT     PORTB, R16                ; Turn the left display on
        CALL    DELAY_10ms                ; Wait for about 10 milliseconds

        LDI     R16, 0x03                 ; Turn both displays off
        OUT     PORTB, R16                ; Disable both displays
        LDI     R21, 3                    ; Load the right digit, 3, into R21
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 3 to PORTD
        LDI     R16, 0x02                 ; PB1 = 0 and PB0 = 1
        OUT     PORTB, R16                ; Turn the right display on
        CALL    DELAY_10ms                ; Wait for about 10 milliseconds

        RJMP    L1                        ; Repeat scanning both displays

;***********************************************************************
; SUBROUTINE: DISPLAY_ON_7SEGMENT
; Input: R21 = number from 0 to 15
; Output: Sends the corresponding segment pattern to PORTD
;***********************************************************************
DISPLAY_ON_7SEGMENT:                      ; Beginning of the look-up subroutine
        PUSH    R0                        ; Save R0
        PUSH    ZL                        ; Save the low byte of Z
        PUSH    ZH                        ; Save the high byte of Z

        LDI     ZL, LOW(SEG_TABLE*2)      ; Load the low byte of the table address
        LDI     ZH, HIGH(SEG_TABLE*2)     ; Load the high byte of the table address

        ANDI    R21, 0x0F                 ; Keep only values from 0 to 15
        ADD     ZL, R21                   ; Add the number to the table address
        ADC     ZH, R1                    ; Add the carry to the high byte of Z

        LPM     R0, Z                     ; Read the pattern from program memory
        OUT     PORTD, R0                 ; Send the pattern to the seven segments

        POP     ZH                        ; Restore the high byte of Z
        POP     ZL                        ; Restore the low byte of Z
        POP     R0                        ; Restore R0
        RET                               ; Return to the calling program

;***********************************************************************
; SUBROUTINE: DELAY_10ms (ABOUT 10 ms AT 16 MHz)
;***********************************************************************
DELAY_10ms:                               ; Beginning of the delay subroutine
        PUSH    R24                       ; Save R24
        PUSH    R25                       ; Save R25

        LDI     R24, LOW(DELAY_CNT)       ; Load the low byte of the delay count
        LDI     R25, HIGH(DELAY_CNT)      ; Load the high byte of the delay count

DELAY_10ms_LOOP:                          ; Beginning of the delay loop
        SBIW    R24, 1                    ; Subtract one from the 16-bit counter
        BRNE    DELAY_10ms_LOOP           ; Repeat until the counter reaches zero

        POP     R25                       ; Restore R25
        POP     R24                       ; Restore R24
        RET                               ; Return to the calling program

;***********************************************************************
; LOOK-UP TABLE
; Common cathode: 1 = segment ON, bit 7 = decimal point OFF
; Bit order: DP G F E D C B A
;***********************************************************************
SEG_TABLE:                                ; Segment patterns for numbers 0 to F
        .DB     0x3F, 0x06                ; Numbers 0 and 1
        .DB     0x5B, 0x4F                ; Numbers 2 and 3
        .DB     0x66, 0x6D                ; Numbers 4 and 5
        .DB     0x7D, 0x07                ; Numbers 6 and 7
        .DB     0x7F, 0x6F                ; Numbers 8 and 9
        .DB     0x77, 0x7C                ; Letters A and b
        .DB     0x39, 0x5E                ; Letters C and d
        .DB     0x79, 0x71                ; Letters E and F
