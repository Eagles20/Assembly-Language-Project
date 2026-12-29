
; Title:         EBLab11.asm
; Author:        Eric Bikorimana
; Created:       11/18/2026
; Last Modified: 11/19/2026
; Purpose:       Use a Pin Change Interrupt on PB7 to control the LED on PB5.
;
; Project name:  Lab11 Interrupt
; Filename:      Lab11_EB.asm
;

            .ORG 0                  ; Location for reset
            JMP MAIN

            .ORG 0x06               ; Location for PCINT0
            JMP PCINT0_ISR          ; Jump to interrupt service routine

MAIN:
            LDI R20, HIGH(RAMEND)   ; Set up stack pointer
            OUT SPH, R20
            LDI R20, LOW(RAMEND)
            OUT SPL, R20

            SBI DDRB, 5             ; Set PB5 as output (LED)
            CBI PORTB, 5            ; Turn LED off

            CBI DDRB, 7             ; Set PB7 as input
            SBI PORTB, 7            ; Enable pull-up resistor on PB7

            LDI R22, 0              ; Initialize LED control register

            ; Enable PB7 Pin Change Interrupt
            LDI R20, 0b10000000
            STS PCMSK0, R20         ; Enable PCINT7

            ; Clear pending interrupt flag
            LDI R20, (1<<PCIF0)
            OUT PCIFR, R20

            ; Enable PORTB Pin Change Interrupt
            LDI R20, (1<<PCIE0)
            STS PCICR, R20

            SEI                     ; Enable global interrupts

LOOP:       RJMP LOOP              ; Stay in the main loop

PCINT0_ISR:
            IN R20, PORTB           ; Read current PORTB output
            ANDI R20, 0b11011111    ; Clear only PB5
            OR R20, R22             ; Apply LED state from R22
            OUT PORTB, R20          ; Update PORTB without changing other bits
            COM R22                 ; Alternate R22 between 0 and 255
            ANDI R22, 0b00100000    ; Keep only bit 5 for the next LED state

            RETI                    ; Return from interrupt
