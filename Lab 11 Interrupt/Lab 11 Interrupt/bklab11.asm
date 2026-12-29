
;***********************************************************************
;* Title:         Lab 11 - Interrupts and ISRs
;* Author:        Eric Bikorimana
;* Created:       11/18/2026
;* Last Modified: 11/20/2026
;* Purpose:       Demonstrate pin change and timer interrupts using
;*                the ATmega328PB microcontroller.
;* Project name:  BE_Lab 11 Interrupts
;* Filename:      bklab11.asm
;***********************************************************************

.include "m328PBdef.inc"


.EQU ACTIVITY       = 1             ; Select Activity 1, 2, or 3
.EQU LED_PIN        = 5             ; LED connected to PB5
.EQU BUTTON_PIN     = 7             ; Button connected to PB7
.EQU TIMER_START    = 10000         ; Timer1 preload for 0.25 second
.EQU COMPARE_VAL    = 30000         ; Timer1 CTC value for 0.25 second


            .ORG 0x0000             ; Reset vector
            JMP MAIN                ; Jump to main program

.IF ACTIVITY == 1
            .ORG 0x0006             ; Pin Change Interrupt 0 vector
            JMP PCINT0_ISR          ; Jump to pin change ISR
.ENDIF

.IF ACTIVITY == 3
            .ORG 0x0016             ; Timer1 Compare Match A vector
            JMP TIMER1_COMPA_ISR    ; Jump to Timer1 ISR
.ENDIF


            .ORG 0x0100             ; Locate main program after vectors

MAIN:
            LDI R16, HIGH(RAMEND)   ; Load high byte of stack address
            OUT SPH, R16            ; Initialize stack pointer high byte

            LDI R16, LOW(RAMEND)    ; Load low byte of stack address
            OUT SPL, R16            ; Initialize stack pointer low byte

.IF ACTIVITY == 1
            RJMP ACTIVITY1          ; Run Activity 1
.ENDIF

.IF ACTIVITY == 2
            RJMP ACTIVITY2          ; Run Activity 2
.ENDIF

.IF ACTIVITY == 3
            RJMP ACTIVITY3          ; Run Activity 3
.ENDIF


;=======================================================================
; ACTIVITY 1 - PIN CHANGE INTERRUPT
; PB7 button controls the LED connected to PB5.
;=======================================================================

.IF ACTIVITY == 1

ACTIVITY1:
            SBI DDRB, LED_PIN       ; Configure PB5 as output
            CBI PORTB, LED_PIN      ; Turn LED off

            CBI DDRB, BUTTON_PIN    ; Configure PB7 as input
            CBI PORTB, BUTTON_PIN   ; Keep internal pull-up disabled

            LDI R16, (1<<PCINT7)    ; Enable pin change interrupt for PB7
            STS PCMSK0, R16         ; Store mask in Pin Change Mask 0

            LDI R16, (1<<PCIF0)     ; Load Pin Change Interrupt Flag 0
            OUT PCIFR, R16          ; Clear any pending interrupt flag

            LDI R16, (1<<PCIE0)     ; Enable Pin Change Interrupt group 0
            STS PCICR, R16          ; Store setting in Pin Change Control

            SEI                     ; Enable global interrupts

ACTIVITY1_LOOP:
            RJMP ACTIVITY1_LOOP     ; Wait for button interrupt


PCINT0_ISR:
            PUSH R16                ; Save register R16
            IN R16, SREG            ; Read status register
            PUSH R16                ; Save status register

		    SBIS PINB, BUTTON_PIN   ; Skip next instruction if button released
            SBI PINB, LED_PIN       ; Toggle LED when button is pressed

            POP R16                 ; Restore saved status register
            OUT SREG, R16           ; Restore status register
            POP R16                 ; Restore register R16

            RETI                    ; Return from interrupt

.ENDIF


;=======================================================================
; ACTIVITY 2 - TIMER1 DELAY USING POLLING
; Timer1 creates a 0.25-second delay using overflow polling.
;=======================================================================

.IF ACTIVITY == 2

ACTIVITY2:
            SBI DDRB, LED_PIN       ; Configure PB5 as output
            CBI PORTB, LED_PIN      ; Turn LED off

            LDI R16, 0x00           ; Load zero
            STS TCCR1A, R16         ; Set Timer1 Control Register A to zero
            STS TCCR1B, R16         ; Stop Timer1 and clear its settings

ACTIVITY2_LOOP:
            SBI PINB, LED_PIN       ; Toggle LED on PB5
            CALL TIMER1_DELAY       ; Call 0.25-second delay
            RJMP ACTIVITY2_LOOP     ; Repeat continuously


TIMER1_DELAY:
            LDI R16, 0x00           ; Load zero
            STS TCCR1B, R16         ; Stop Timer1 before loading it

            LDI R16, HIGH(TIMER_START) ; Load high byte of preload value
            STS TCNT1H, R16         ; Store high byte in Timer1 counter

            LDI R16, LOW(TIMER_START)  ; Load low byte of preload value
            STS TCNT1L, R16         ; Store low byte in Timer1 counter

            LDI R16, (1<<TOV1)      ; Load Timer1 Overflow Flag
            OUT TIFR1, R16          ; Clear previous overflow flag

            LDI R16, (1<<CS12)      ; Select prescaler 256
            STS TCCR1B, R16         ; Start Timer1

TIMER1_WAIT:
            IN R16, TIFR1           ; Read Timer1 Interrupt Flag Register
            SBRS R16, TOV1          ; Skip next instruction if overflow set
            RJMP TIMER1_WAIT        ; Continue waiting for overflow

            LDI R16, 0x00           ; Load zero
            STS TCCR1B, R16         ; Stop Timer1

            LDI R16, (1<<TOV1)      ; Load Timer1 Overflow Flag
            OUT TIFR1, R16          ; Clear overflow flag

            RET                     ; Return to calling program

.ENDIF


;=======================================================================
; ACTIVITY 3 - TIMER1 COMPARE MATCH INTERRUPT
; Timer1 generates an interrupt every 0.25 s.
; The ISR toggles the LED while the main loop continues running.
;=======================================================================

.IF ACTIVITY == 3

ACTIVITY3:
            SBI DDRB, LED_PIN       ; Configure PB5 as output
            CBI PORTB, LED_PIN      ; Turn LED off

            LDI R16, 0x00           ; Load zero
            STS TCCR1A, R16         ; Set Timer1 Control Register A to zero
            STS TCCR1B, R16         ; Stop Timer1 and clear its settings

            STS TCNT1H, R16         ; Clear Timer1 counter high byte
            STS TCNT1L, R16         ; Clear Timer1 counter low byte

            LDI R16, HIGH(COMPARE_VAL) ; Load high byte of compare value
            STS OCR1AH, R16         ; Store high byte in Output Compare A

            LDI R16, LOW(COMPARE_VAL)  ; Load low byte of compare value
            STS OCR1AL, R16         ; Store low byte in Output Compare A

            LDI R16, (1<<OCF1A)     ; Load Timer1 Compare Match A flag
            OUT TIFR1, R16          ; Clear any pending compare flag

            LDI R16, (1<<OCIE1A)    ; Enable Timer1 Compare Match A interrupt
            STS TIMSK1, R16         ; Store setting in Timer1 Interrupt Mask

            LDI R16, (1<<WGM12)     ; Select Timer1 CTC mode
            STS TCCR1B, R16         ; Configure Timer1 while stopped

            LDI R16, (1<<WGM12)|(1<<CS12) ; CTC mode, prescaler 256
            STS TCCR1B, R16         ; Start Timer1

            SEI                     ; Enable global interrupts

ACTIVITY3_LOOP:
            NOP                     ; Main program can perform other work
            RJMP ACTIVITY3_LOOP     ; Continue main program loop


TIMER1_COMPA_ISR:
            PUSH R16                ; Save register R16
            IN R16, SREG            ; Read status register
            PUSH R16                ; Save status register

            SBI PINB, LED_PIN       ; Toggle LED on PB5

            POP R16                 ; Restore saved status register
            OUT SREG, R16           ; Restore status register
            POP R16                 ; Restore register R16

            RETI                    ; Return from interrupt

.ENDIF
