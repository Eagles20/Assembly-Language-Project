;***********************************************************************
;* Title:         Lab10_Program
;* Author:        Eric Bikorimana
;* Created:       11/09/2026
;* Last Modified: 11/12/2026
;* Purpose:       Activities 1 to 5 in one file. Show 7, 9 and 5, then 23
;*                by scanning two displays, then run a 60-second timer
;*                (00 to 59) on two 7-segment displays. The LED blinks at
;*                1 Hz. A button press keeps the LED solid on for about
;*                3 seconds while the count KEEPS RUNNING.
;*                Activities 1 to 4 stay on the displays until the
;*                button is pressed, then the next activity starts.
;* Project name:  Lab10_EB_SevenSegment
;* Filename:      main.asm
;*
;
;***********************************************************************

        .INCLUDE"m328pbdef.inc"           ; Register and bit names for the ATmega328PB

;-----------------------------------------------------------------------
; Constants
;-----------------------------------------------------------------------
        .EQU    BOTH_OFF = 0x83           ; PB7 pull-up on, PB1 = 1 and PB0 = 1 (displays off)
        .EQU    LEFT_ON = 0x82            ; PB7 pull-up on, PB0 = 0 (left on), PB1 = 1 (right off)
        .EQU    RIGHT_ON = 0x81           ; PB7 pull-up on, PB1 = 0 (right on), PB0 = 1 (left off)
        .EQU    TEST_VALUE = 5            ; Number shown in Activity 3
        .EQU    LED_PIN = 5               ; PB5 controls the board LED
        .EQU    BUTTON_PIN = 7            ; PB7 reads the board button
        .EQU    REFRESH_COUNT = 25        ; 25 refreshes x 20 ms = half a second
        .EQU    BUTTON_PERIODS = 6        ; Button response lasts 6 half-seconds (about 3 s)
        .EQU    DELAY_CNT = 39983         ; About 10 ms; tuned so 25 refreshes = 0.5 s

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
        LDI     R20, 0xFF                 ; All eight PORTD pins are outputs
        OUT     DDRD, R20                 ; PORTD drives the seven segments
        LDI     R20, 0x23                 ; PB0, PB1 and PB5 are outputs
        OUT     DDRB, R20                 ; Display selectors and LED
        LDI     R16, BOTH_OFF             ; Both displays off, LED off, PB7 pull-up on
        OUT     PORTB, R16                ; Send the setting to PORTB

;***********************************************************************
; ACTIVITY 1 - SHOW THE NUMBER 7 ON THE LEFT DISPLAY
;***********************************************************************
ACTIVITY1:                                ; Beginning of Activity 1
        LDI     R20, 0b00000111           ; Segments A, B and C make the number 7
        OUT     PORTD, R20                ; Send the pattern to the segments
        LDI     R16, LEFT_ON              ; Select the left display
        OUT     PORTB, R16                ; Turn the left display on
        CALL    WAIT_FOR_BUTTON           ; Keep 7 visible until the button is pressed

;***********************************************************************
; ACTIVITY 2 - SHOW THE NUMBER 9 ON THE SAME DISPLAY
;***********************************************************************
ACTIVITY2:
        LDI     R20, 0b01101111           ; Segments A, B, C, D, F and G make the number 9
        OUT     PORTD, R20                ; Send the pattern to the segments
        CALL    WAIT_FOR_BUTTON           ; Keep 9 visible until the button is pressed

;***********************************************************************
; ACTIVITY 3 - SHOW A NUMBER USING THE LOOK-UP TABLE
;***********************************************************************
ACTIVITY3:
        LDI     R20, TEST_VALUE           ; Put the number to show into R20
        CALL    DISPLAY_ON_7SEGMENT       ; Look up the pattern and send it to PORTD
        CALL    WAIT_FOR_BUTTON           ; Keep the number visible until the button is pressed

;***********************************************************************
; ACTIVITY 4 - SHOW 23 ON TWO DISPLAYS BY SCANNING (until button)
;***********************************************************************
ACTIVITY4:                                ; Beginning of Activity 4
ACTIVITY4_LOOP:                           ; Repeat the scanning
        LDI     R20, 2                    ; Left digit is 2
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 2 to PORTD
        LDI     R16, LEFT_ON              ; PB1 = 1, PB0 = 0
        OUT     PORTB, R16                ; Left display on, right display off
        CALL    DELAY_10ms                ; Wait for a while (about 10 ms)
        LDI     R20, 3                    ; Right digit is 3
        CALL    DISPLAY_ON_7SEGMENT       ; Send the pattern for 3 to PORTD
        LDI     R16, RIGHT_ON             ; PB1 = 0, PB0 = 1
        OUT     PORTB, R16                ; Left display off, right display on
        CALL    DELAY_10ms                ; Wait for a while (about 10 ms)
        SBIC    PINB, BUTTON_PIN          ; Skip next line if the button is pressed
        RJMP    ACTIVITY4_LOOP            ; Not pressed: keep scanning 23
        CALL    WAIT_RELEASE              ; Wait until the button is let go

;***********************************************************************
; ACTIVITY 5 - 60-SECOND TIMER ON TWO DISPLAYS WITH BUTTON
;***********************************************************************
ACTIVITY5:                                ; Beginning of Activity 5
        LDI     R16, BOTH_OFF             ; Displays off, LED off, PB7 pull-up on again
        OUT     PORTB, R16                ; Send the setting to PORTB
        CLR     R18                       ; Ones digit starts at 0
        CLR     R19                       ; Tens digit starts at 0
        CLR     R22                       ; No button response is running

;-----------------------------------------------------------------------
; MAIN LOOP - one pass = one second
;-----------------------------------------------------------------------
MAIN_LOOP:                                ; Start of one second
        SBI     PORTB, LED_PIN            ; LED on for the first half-second
        CALL    HALF_SECOND               ; Show the count for 0.5 s and watch the button
        TST     R22                       ; Is a button response still running?
        BRNE    SECOND_HALF               ; Yes, keep the LED on
        CBI     PORTB, LED_PIN            ; No, LED off for the second half-second
SECOND_HALF:                              ; Second half of the second
        CALL    HALF_SECOND               ; Show the count for 0.5 s and watch the button
        INC     R18                       ; One more second: increase the ones digit
        CPI     R18, 10                   ; Did the ones digit reach 10?
        BRLO    MAIN_LOOP                 ; No, start the next second
        CLR     R18                       ; Yes, ones digit goes back to 0
        INC     R19                       ; Increase the tens digit
        CPI     R19, 6                    ; Did the tens digit reach 6 (60 seconds)?
        BRLO    MAIN_LOOP                 ; No, start the next second
        CLR     R19                       ; Yes, the timer goes back to 00
        RJMP    MAIN_LOOP                 ; Start the next second

;***********************************************************************
; SUBROUTINE: HALF_SECOND
; Refreshes both displays 25 times (about 0.5 s). After every refresh
; it checks the button, so no press is missed and the count never stops.
; A press reloads R22. R22 counts down once per half-second.
;***********************************************************************
HALF_SECOND:                              ; Beginning of the half-second routine
        LDI     R23, REFRESH_COUNT        ; Number of refreshes
HALF_SECOND_LOOP:                         ; Repeat the refresh
        CALL    DISPLAY_COUNT             ; Show both digits (takes about 20 ms)
        SBIS    PINB, BUTTON_PIN          ; Skip next line if the button is released
        LDI     R22, BUTTON_PERIODS       ; Button pressed: start or restart the response
        DEC     R23                       ; One less refresh to do
        BRNE    HALF_SECOND_LOOP          ; Repeat until the counter is zero
        TST     R22                       ; Is a button response running?
        BREQ    HALF_SECOND_DONE          ; No, nothing to count down
        DEC     R22                       ; Yes, one half-second has passed
HALF_SECOND_DONE:                         ; End of the half-second routine
        RET                               ; Return to the caller

;***********************************************************************
; SUBROUTINE: DISPLAY_COUNT
; Tens digit (R19) on the left display, ones digit (R18) on the right.
; Each digit is on for about 10 ms, so one call takes about 20 ms.
;***********************************************************************
DISPLAY_COUNT:                            ; Beginning of the display routine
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
; SUBROUTINE: WAIT_FOR_BUTTON
; Waits until the button is released, then until it is pressed.
;***********************************************************************
WAIT_FOR_BUTTON:                          ; Beginning of the wait routine
        CALL    WAIT_RELEASE              ; Make sure the old press is finished
WAIT_PRESS:                               ; Wait for a new press
        SBIC    PINB, BUTTON_PIN          ; Skip next line if the button is pressed
        RJMP    WAIT_PRESS                ; Not pressed yet: keep waiting
        CALL    DELAY_10ms                ; Wait 10 ms to ignore button bounce
        RET                               ; Return to the caller

;***********************************************************************
; SUBROUTINE: WAIT_RELEASE
; Waits until the button is released.
;***********************************************************************
WAIT_RELEASE:                             ; Beginning of the release wait
        SBIS    PINB, BUTTON_PIN          ; Skip next line if the button is released
        RJMP    WAIT_RELEASE              ; Still pressed: keep waiting
        CALL    DELAY_10ms                ; Wait 10 ms to ignore button bounce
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