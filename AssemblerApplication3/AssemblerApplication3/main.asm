
;***********************************************************************
;* Title:         Lab10_Program (Activity 5 - Main Loop)
;* Author:        Eric Bikorimana
;* Created:       11/09/2026
;* Last Modified: 11/13/2026
;* Purpose:       Count 00 to 59 seconds on two 7-segment displays by
;*                scanning. The LED blinks at 1 Hz. A button press keeps
;*                the LED solid on for about 3 seconds while the count
;*                KEEPS RUNNING.
;* Project name:  MainLoop
;* Filename:      main.asm
;***********************************************************************

        .INCLUDE "m328pbdef.inc"          

;-----------------------------------------------------------------------
; Constants
;-----------------------------------------------------------------------
        .EQU    BOTH_OFF = 0x83           ; PB7 pull-up on, PB1 = 1 and PB0 = 1 (displays off)
        .EQU    LED_PIN = 5               ; PB5 controls the board LED
        .EQU    BUTTON_PIN = 7            ; PB7 reads the board button
        .EQU    REFRESH_COUNT = 25        ; 25 refreshes x 20 ms = half a second
        .EQU    BUTTON_PERIODS = 6        ; Button response lasts 6 half-seconds (about 3 s)
        .EQU    DELAY_CNT = 39983         ; About 10 ms at 16 MHz

        .CSEG                             ; Start of the program code section
        .ORG    0x0000                    ; Reset vector is at address zero
        RJMP    START                     ; Jump over to the start of the program

;***********************************************************************
; INITIALIZATION
;***********************************************************************
START:                                  
        LDI     R16, HIGH(RAMEND)         ; Load the high byte of the last RAM address
        OUT     SPH, R16                  ; Set the high byte of the stack pointer
        LDI     R16, LOW(RAMEND)          ; Load the low byte of the last RAM address
        OUT     SPL, R16                  ; Set the low byte of the stack pointer
        CLR     R1                        ; Keep R1 = 0 
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments

        LDI     R20, 0x23                 ; PB0, PB1 and PB5 are outputs
        OUT     DDRB, R20                 ; Display selectors and LED

        LDI     R16, BOTH_OFF             ; Both displays off, LED off, PB7 pull-up on
        OUT     PORTB, R16                ; Send the setting to PORTB

;***********************************************************************
;  60-SECOND TIMER ON TWO DISPLAYS WITH BUTTON
;***********************************************************************
        CLR     R18                       ; tens digit starts at 0
        CLR     R19                       ; ones digit starts at 0
        CLR     R22                       ; No button response is running

;-----------------------------------------------------------------------
; MAIN LOOP - one pass = one second
;-----------------------------------------------------------------------
MAIN_LOOP:                               
        SBI     PORTB, LED_PIN            ; LED on for the first half-second
        CALL    HALF_SECOND               ; Show the count for 0.5 s and watch the button

        TST     R22                       ; Is a button response still running?
        BRNE    SECOND_HALF               ; Yes, keep the LED on
        CBI     PORTB, LED_PIN            ; No, LED off for the second half-second

SECOND_HALF:                              ; Second half of the second
        CALL    HALF_SECOND               ; Show the count for 0.5 s and watch the button

        INC     R19                       ; One more second: increase the ones digit
        CPI     R19, 10                   ; Did the ones digit reach 10?
        BRLO    MAIN_LOOP                 ; No, start the next second

        CLR     R19                       ; Yes, ones digit goes back to 0
        INC     R18                       ; Increase the tens digit
        CPI     R18, 6                    ; Did the tens digit reach 6 (60 seconds)?
        BRLO    MAIN_LOOP                 ; No, start the next second

        CLR     R18                       ; Yes, the timer goes back to 00
        RJMP    MAIN_LOOP                 ; Start the next second

;***********************************************************************
; SUBROUTINE: HALF_SECOND
; Refreshes both displays 25 times (about 0.5 s).
; Checks the button after every display refresh.
; R22 counts down once per half-second.
; A button press immediately turns on the LED and reloads R22.
;***********************************************************************
HALF_SECOND:                              ; Beginning of the half-second routine
        TST     R22                       ; Is a button response running?
        BREQ    HALF_SECOND_START         ; No, start the refresh
        DEC     R22                       ; Yes, count down one half-second

HALF_SECOND_START:
        LDI     R23, REFRESH_COUNT        ; Number of display refreshes

HALF_SECOND_LOOP:                         ; Repeat the display refresh
        CALL    DISPLAY_COUNT             ; Show both digits
        SBIS    PINB, BUTTON_PIN          ; Skip next instruction if button is released
        RJMP    BUTTON_PRESSED            ; Button is pressed
        RJMP    BUTTON_CHECK_DONE         ; Continue if button is released

BUTTON_PRESSED:
        LDI     R22, BUTTON_PERIODS       ; Start or restart the 3-second response
        SBI     PORTB, LED_PIN            ; Turn the LED on immediately

BUTTON_CHECK_DONE:
        DEC     R23                       ; One less refresh to do
        BRNE    HALF_SECOND_LOOP          ; Repeat until the counter is zero

        RET                               ; Return to the caller

;***********************************************************************
; SUBROUTINE: DISPLAY_COUNT
; ones digit (R19) on the left display, tens digit (R18).
; Each digit is on for about 10 ms, so one call takes about 20 ms.
;***********************************************************************
DISPLAY_COUNT:                            
        SBI     PORTB, 0                  ; Turn off the left display
        SBI     PORTB, 1                  ; Turn off the right display

        MOV     R20, R19                  ; Copy the tens digit into R20
        CALL    DISPLAY_ON_7SEGMENT       ; Send the tens pattern to PORTD

        CBI     PORTB, 0                  ; Select the left display
        SBI     PORTB, 1                  ; Keep the right display off
        CALL    DELAY_10ms                ; Left display on for about 10 ms

        SBI     PORTB, 0                  ; Turn off the left display
        SBI     PORTB, 1                  ; Turn off the right display

        MOV     R20, R18                  ; Copy the ones digit into R20
        CALL    DISPLAY_ON_7SEGMENT       ; Send the ones pattern to PORTD

        SBI     PORTB, 0                  ; Keep the left display off
        CBI     PORTB, 1                  ; Select the right display
        CALL    DELAY_10ms                ; Right display on for about 10 ms

        SBI     PORTB, 0                  ; Turn off the left display
        SBI     PORTB, 1                  ; Turn off the right display
        RET                               ; Return to the caller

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
