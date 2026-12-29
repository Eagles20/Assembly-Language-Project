
;***************************************************************************
;* Title: Lab 10 - Activity 5 (Based on Lab 6 - Main Loop)
;* Author: Eric Bikorimana
;* Created: 09/25/2026 2:30 PM
;* Last Modified: 11/12/2026
;* Purpose: Blink the LED, count seconds from 00 to 59, display the count
;*          on two seven-segment displays, and respond to the button.
;* Project name: Lab10_Activity5
;* Filename: main.asm
;***************************************************************************

.INCLUDE "m328PBdef.inc"             ; Load ATmega328PB register definitions.

;===========================================================================
; CONSTANTS
;
; The display refresh function takes about 20 ms.
; Twenty-five refreshes make approximately half a second.
; Six half-second delays make the button response last about three seconds.
;===========================================================================

.EQU LED_PIN = 5                     ; PB5 controls the LED.
.EQU DELAY_COUNT = 25                ; Number of display refreshes.
.EQU BUTTON_PERIODS = 6              ; Six half-second delays.

;===========================================================================
; INITIALIZATION
;
; Set the stack pointer for CALL and RET.
; Configure the LED, button, display selection pins, and PORTD.
;===========================================================================

.ORG 0x0000                          ; Set the program reset address.

RESET:                               ; Start initialization.

    LDI R24, HIGH(RAMEND)            ; Load the high byte of RAMEND.
    OUT SPH, R24                     ; Set the high byte of the stack pointer.

    LDI R24, LOW(RAMEND)             ; Load the low byte of RAMEND.
    OUT SPL, R24                     ; Set the low byte of the stack pointer.

;--------------------------- PORT INITIALIZATION ---------------------------

    SBI DDRB, LED_PIN                ; Set PB5 as an output.
    CBI PORTB, LED_PIN               ; Start with the LED off.

    CBI DDRB, 7                      ; Set PB7 as the button input.
    SBI PORTB, 7                     ; Enable the PB7 pull-up.

    SBI DDRB, 0                      ; Set PB0 as an output for display 1.
    SBI DDRB, 1                      ; Set PB1 as an output for display 2.

    SBI PORTB, 0                     ; Turn display 1 off.
    SBI PORTB, 1                     ; Turn display 2 off.

    LDI R24, 0xFF                    ; Load all ones into R24.
    OUT DDRD, R24                    ; Set all PORTD pins as outputs.

    CLR R19                          ; R19 holds the seconds ones digit.
    CLR R20                          ; R20 holds the seconds tens digit.

    CLR R24                          ; Clear the temporary register.
    OUT PORTD, R24                   ; Turn all display segments off.

;===========================================================================
; MAIN LOOP - ACTIVITY 1
;
; Turn the LED on and off.
; Each delay lasts approximately half a second.
; The display is refreshed during both delays.
;===========================================================================

MAIN_LOOP:                           ; Repeat the program forever.

    SBI PORTB, LED_PIN               ; Turn the LED on.
    CALL DELAY_FUNCTION              ; Wait about half a second.

    CBI PORTB, LED_PIN               ; Turn the LED off.
    CALL DELAY_FUNCTION              ; Wait about half a second.

;===========================================================================
; ACTIVITY 2 - SECONDS COUNTER
;
; R19 is the ones digit and R20 is the tens digit.
; Increase the count once per complete LED blink cycle.
; After 59, return the count to 00.
;===========================================================================

ACTIVITY2_SECONDS:                   ; Update the seconds count.

    INC R19                          ; Increase the seconds ones digit.

    LDI R24, 10                      ; Load ten, the ones-digit limit.
    SUB R19, R24                     ; Check whether the ones digit reached ten.

    BREQ ONES_REACHED_TEN            ; If equal, carry into the tens digit.

    ADD R19, R24                     ; Restore the ones digit if below ten.
    RJMP ACTIVITY3_DISPLAY           ; Continue to display the count.

ONES_REACHED_TEN:                    ; The ones digit reached ten.

    CLR R19                          ; Reset the ones digit to zero.
    INC R20                          ; Increase the seconds tens digit.

    LDI R24, 6                       ; Load six, the minute rollover value.
    SUB R20, R24                     ; Check whether the count reached sixty.

    BREQ SECONDS_REACHED_SIXTY       ; If equal, reset the count to 00.

    ADD R20, R24                     ; Restore the tens digit if below six.
    RJMP ACTIVITY3_DISPLAY           ; Continue to display the count.

SECONDS_REACHED_SIXTY:               ; The count reached sixty seconds.

    CLR R20                          ; Reset the tens digit to zero.

;===========================================================================
; ACTIVITY 3 - SEVEN-SEGMENT DISPLAY
;
; R20 holds the tens digit.
; R19 holds the ones digit.
; Use the Activity 4 method to display both digits.
;===========================================================================

ACTIVITY3_DISPLAY:                   ; Display the current seconds count.

    CALL DISPLAY_COUNT               ; Display both digits on the displays.

;===========================================================================
; ACTIVITY 4 - CHECK THE BUTTON
;
; The button is active-LOW.
; SBIS skips the CALL when PB7 is high (released).
; When PB7 is low (pressed), run the button response.
;===========================================================================

ACTIVITY4_BUTTON:                    ; Check whether the button is pressed.

    SBIS PINB, 7                     ; Skip the CALL if PB7 is high.
    CALL BUTTON_PRESS_FUNCTION      ; Respond if PB7 is low.

    RJMP MAIN_LOOP                   ; Start the next blink cycle.

;===========================================================================
; FUNCTION 1 - DISPLAY BOTH DIGITS
;
; Use the same display-selection method from Activity 4.
; PB0 selects the first display.
; PB1 selects the second display.
;===========================================================================

DISPLAY_COUNT:                       ; Start displaying the count.

;--------------------------- DISPLAY TENS DIGIT ----------------------------

    CBI PORTB, 0                     ; Select the first display.
    SBI PORTB, 1                     ; Keep the second display off.

    MOV R21, R20                     ; Copy the tens digit into R21.
    CALL DISPLAY_ON_7SEGMENT        ; Get its seven-segment pattern.
    CALL DELAY_10ms                  ; Keep the first display on briefly.

;--------------------------- DISPLAY ONES DIGIT ----------------------------

    SBI PORTB, 0                     ; Turn the first display off.
    CBI PORTB, 1                     ; Select the second display.

    MOV R21, R19                     ; Copy the ones digit into R21.
    CALL DISPLAY_ON_7SEGMENT        ; Get its seven-segment pattern.
    CALL DELAY_10ms                  ; Keep the second display on briefly.

    SBI PORTB, 0                     ; Turn the first display off.
    SBI PORTB, 1                     ; Turn the second display off.

    RET                              ; Return to the calling function.

;===========================================================================
; FUNCTION 2 - DISPLAY A NUMBER ON THE SEVEN-SEGMENT DISPLAY
;
; This is the lookup-table method from Activity 4.
; R21 contains the number to display.
; PORTD receives the correct segment pattern.
;===========================================================================

DISPLAY_ON_7SEGMENT:

    PUSH R0                          ; Save R0.
    PUSH R22                         ; Save R22.
    PUSH R23                         ; Save R23.
    PUSH ZL                          ; Save the low byte of Z.
    PUSH ZH                          ; Save the high byte of Z.

    LDI ZH, HIGH(SEG_TABLE*2)        ; Load the high byte of the table address.
    LDI ZL, LOW(SEG_TABLE*2)         ; Load the low byte of the table address.

    MOV R22, R21                     ; Copy the number into R22.
    ANDI R22, 0x0F                   ; Keep only the lower four bits.

    CLR R23                          ; Clear R23 for the address calculation.
    ADD ZL, R22                      ; Add the digit to the table address.
    ADC ZH, R23                      ; Add any carry to the high byte.

    LPM R0, Z                        ; Read the segment pattern from the table.
    OUT PORTD, R0                   ; Send the pattern to PORTD.

    POP ZH                           ; Restore the high byte of Z.
    POP ZL                           ; Restore the low byte of Z.
    POP R23                          ; Restore R23.
    POP R22                          ; Restore R22.
    POP R0                           ; Restore R0.

    RET                              ; Return to the calling function.

;===========================================================================
; FUNCTION 3 - DISPLAY REFRESH DELAY
;
; Refresh both displays 25 times.
; Each refresh takes about 20 ms.
; This gives approximately half a second.
;===========================================================================

DELAY_FUNCTION:

    LDI R23, DELAY_COUNT             ; Load 25 display refreshes.

DELAY_DISPLAY_LOOP:

    CALL DISPLAY_COUNT               ; Refresh both seven-segment displays.
    DEC R23                          ; Subtract one from the refresh counter.
    BRNE DELAY_DISPLAY_LOOP          ; Repeat until R23 reaches zero.

    RET                              ; Return to the calling function.

;===========================================================================
; FUNCTION 4 - BUTTON-PRESS RESPONSE
;
; Turn the LED on and call the display-refresh delay six times.
; The displays continue showing the count during the response.
; The seconds counter pauses during this response.
;===========================================================================

BUTTON_PRESS_FUNCTION:

    LDI R22, BUTTON_PERIODS          ; R22 counts the six response periods.
    SBI PORTB, LED_PIN               ; Turn the LED on.

BUTTON_RESPONSE_LOOP:

    CALL DELAY_FUNCTION              ; Refresh the displays for about half a second.
    DEC R22                          ; Count down one response period.
    BRNE BUTTON_RESPONSE_LOOP        ; Repeat until six periods finish.

    CBI PORTB, LED_PIN               ; Turn the LED off.

    RET                              ; Return to the main program.

;===========================================================================
; FUNCTION 5 - APPROXIMATELY 10 ms DELAY
;
; This delay is used when selecting each seven-segment display.
;===========================================================================

DELAY_10ms:

    LDI R24, LOW(40000)              ; Load the low byte of 40000.
    LDI R25, HIGH(40000)             ; Load the high byte of 40000.

DELAY_10ms_LOOP:

    SBIW R24, 1                      ; Subtract one from the delay counter.
    BRNE DELAY_10ms_LOOP             ; Repeat until the counter reaches zero.

    RET                              ; Return from the delay function.

;===========================================================================
; FUNCTION 6 - SEVEN-SEGMENT LOOKUP TABLE
;
; Common-cathode display patterns.
; A = PD0, B = PD1, C = PD2, D = PD3,
; E = PD4, F = PD5, G = PD6, DP = PD7.
;===========================================================================

SEG_TABLE:

    .DB 0x3F, 0x06                 ; Digit 0 and Digit 1.
    .DB 0x5B, 0x4F                 ; Digit 2 and Digit 3.
    .DB 0x66, 0x6D                 ; Digit 4 and Digit 5.
    .DB 0x7D, 0x07                 ; Digit 6 and Digit 7.
    .DB 0x7F, 0x6F                 ; Digit 8 and Digit 9.
    .DB 0x77, 0x7C                 ; Letter A and Letter b.
    .DB 0x39, 0x5E                 ; Letter C and Letter d.
    .DB 0x79, 0x71                 ; Letter E and Letter F.