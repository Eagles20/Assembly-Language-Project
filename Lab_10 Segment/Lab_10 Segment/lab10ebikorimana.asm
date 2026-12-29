;***********************************************************************
;* Title:         Lab10_Program (Activities 1 to 4)
;* Author:        Eric Bikorimana
;* Created:       11/09/2026
;* Last Modified: 11/12/2026
;* Purpose:       Seven-segment display, stand-alone program. Each activity
;*                is the lab's own code. Set ACTIVITY below to 1, 2, 3 or 4,
;*                then build and run it on the board.
;*                1 = show 7    2 = show 9    3 = show 5 (look-up table)
;*                4 = show 23 on two displays by scanning
;* Project name:  Lab10_EB_Act1to4
;* Filename:      Lab10_EB_Act1to4.asm
;*
;* 
;***********************************************************************

        .INCLUDE"m328pbdef.inc"           ; Register and bit names for the ATmega328PB

;-----------------------------------------------------------------------
; Constants
;-----------------------------------------------------------------------
        .EQU    ACTIVITY = 4              ; Which activity to build: 1, 2, 3 or 4
        .EQU    TEST_VALUE = 5            ; Number shown in Activity 3
        .EQU    DELAY_CNT = 39983         ; SBIW loop count for about 10 ms at 16 MHz

        .CSEG                             ; Start of the program code section
        .ORG    0x0000                    ; Reset vector is at address zero
        RJMP    START                     ; Jump over to the start of the program

;***********************************************************************
; INITIALIZATION
;***********************************************************************
START:                                    ; Beginning of the program
        LDI     R16, HIGH(RAMEND)         ; Load the high byte of the last RAM address
        OUT     SPH, R16                  ; Set the high byte of the stack pointer
        LDI     R16, LOW(RAMEND)          ; Load the low byte of the last RAM address
        OUT     SPL, R16                  ; Set the low byte of the stack pointer
        CLR     R1                        ; Keep R1 = 0 (used by ADC in the table lookup)

;***********************************************************************
; ACTIVITY 1 - SHOW THE NUMBER 7 (lab program)
;***********************************************************************
        .IF     ACTIVITY == 1             ; Assemble this block only for Activity 1
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments
        LDI     R20, 0b00000111           ; Segments A, B and C make the number 7
        OUT     PORTD, R20                ; Send the pattern to the segments
        LDI     R20, 0x03                 ; PB0 and PB1 are outputs (display selectors)
        OUT     DDRB, R20                 ; Needed because the cathodes are wired to PORTB
        LDI     R16, 0x02                 ; PB1 = 1, PB0 = 0: left display on
        OUT     PORTB, R16                ; Turn the left display on
HERE1:  RJMP    HERE1                     ; Stay here forever, 7 stays on the display
        .ENDIF

;***********************************************************************
; ACTIVITY 2 - SHOW THE NUMBER 9 (lab program changed to 9)
;***********************************************************************
        .IF     ACTIVITY == 2             ; Assemble this block only for Activity 2
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments
        LDI     R20, 0b01101111           ; Segments A, B, C, D, F and G make the number 9
        OUT     PORTD, R20                ; Send the pattern to the segments
        LDI     R20, 0x03                 ; PB0 and PB1 are outputs (display selectors)
        OUT     DDRB, R20                 ; Needed because the cathodes are wired to PORTB
        LDI     R16, 0x02                 ; PB1 = 1, PB0 = 0: left display on
        OUT     PORTB, R16                ; Turn the left display on
HERE2:  RJMP    HERE2                     ; Stay here forever, 9 stays on the display
        .ENDIF

;***********************************************************************
; ACTIVITY 3 - SHOW A NUMBER WITH THE LOOK-UP TABLE
;***********************************************************************
        .IF     ACTIVITY == 3             ; Assemble this block only for Activity 3
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments
        LDI     R20, 0x03                 ; PB0 and PB1 are outputs (display selectors)
        OUT     DDRB, R20                 ; Needed because the cathodes are wired to PORTB
        LDI     R20, TEST_VALUE           ; Put the number to show into R20
        CALL    DISPLAY_ON_7SEGMENT       ; Look up the pattern and send it to PORTD
        LDI     R16, 0x02                 ; PB1 = 1, PB0 = 0: left display on
        OUT     PORTB, R16                ; Turn the left display on
HERE3:  RJMP    HERE3                     ; Stay here forever, the number stays on
        .ENDIF

;***********************************************************************
; ACTIVITY 4 - SHOW 23 BY SCANNING (lab program)
;***********************************************************************
        .IF     ACTIVITY == 4             ; Assemble this block only for Activity 4
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments
        LDI     R20, 0x03                 ; (could do 0xFF to set all bits to outs)
        OUT     DDRB, R20                 ; Set Port B.0 and B.1 as outputs
L1:     LDI     R20, 2                    ; Left digit is 2
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 2 to PORTD
        LDI     R16, 0x02                 ; Set Port B.1 to 1, B.0 to 0
        OUT     PORTB, R16                ; Turns left display on, right display off
        CALL    DELAY_10ms                ; Wait for a while
        LDI     R20, 3                    ; Right digit is 3
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 3 to PORTD
        LDI     R16, 0x01                 ; Set Port B.1 to 0, B.0 to 1
        OUT     PORTB, R16                ; Turns left display off, right display on
        CALL    DELAY_10ms                ; Wait for a while
        RJMP    L1                        ; Scan again and again
        .ENDIF

;***********************************************************************
; SUBROUTINE: DISPLAY_ON_7SEGMENT
; Input: R20 = number 0 to 15. Sends its pattern to PORTD.
;***********************************************************************
DISPLAY_ON_7SEGMENT:                      ; Beginning of the look-up subroutine
        PUSH    R0                        ; Save R0
        PUSH    ZL                        ; Save the low byte of Z
        PUSH    ZH                        ; Save the high byte of Z
        LDI     ZL, LOW(SEG_TABLE*2)      ; Low byte of the table address (word -> byte)
        LDI     ZH, HIGH(SEG_TABLE*2)     ; High byte of the table address
        ANDI    R20, 0x0F                 ; Keep only 0 to 15 so we stay inside the table
        ADD     ZL, R20                   ; Add the number to the table address
        ADC     ZH, R1                    ; Add the carry (R1 is zero)
        LPM     R0, Z                     ; Read the pattern from program memory
        OUT     PORTD, R0                 ; Send the pattern to the segments
        POP     ZH                        ; Restore the high byte of Z
        POP     ZL                        ; Restore the low byte of Z
        POP     R0                        ; Restore R0
        RET                               ; Return to the caller

;***********************************************************************
; SUBROUTINE: DELAY_10ms (about 10 ms at 16 MHz)
;***********************************************************************
DELAY_10ms:                               ; Beginning of the 10 ms delay
        PUSH    R24                       ; Save R24
        PUSH    R25                       ; Save R25
        LDI     R24, LOW(DELAY_CNT)       ; Low byte of the delay count
        LDI     R25, HIGH(DELAY_CNT)      ; High byte of the delay count
DELAY_10ms_LOOP:                          ; Repeat the delay loop
        SBIW    R24, 1                    ; Subtract one from the 16-bit counter
        BRNE    DELAY_10ms_LOOP           ; Repeat until the counter is zero
        POP     R25                       ; Restore R25
        POP     R24                       ; Restore R24
        RET                               ; Return to the caller

;***********************************************************************
; LOOK-UP TABLE (common cathode: 1 = segment ON, bit 7 = DP is off)
; Bit order: DP G F E D C B A
;***********************************************************************
SEG_TABLE:                                ; Patterns for 0 to F
        .DB     0x3F, 0x06                ; Numbers 0 and 1
        .DB     0x5B, 0x4F                ; Numbers 2 and 3
        .DB     0x66, 0x6D                ; Numbers 4 and 5
        .DB     0x7D, 0x07                ; Numbers 6 and 7
        .DB     0x7F, 0x6F                ; Numbers 8 and 9
        .DB     0x77, 0x7C                ; Letters A and b
        .DB     0x39, 0x5E                ; Letters C and d
        .DB     0x79, 0x71                ; Letters E and F