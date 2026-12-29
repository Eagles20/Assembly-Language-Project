;***********************************************************************
;* Title:         Clock Project
;* Author:        Eric Bikorimana
;* Date:          11/25/2026
;* Date Modified  12/08/2026 3:14 PM
;* Purpose:       Clock on four 7-segment digits. Set MODE = 12 or 24
;*               (12-hour shows a decimal point for PM).
;*                PB7 button resets the time to 12:00 AM (pin change interrupt).
;* Filename:      ebClock.asm
;***********************************************************************

;***********************************************************************
;* DEFINITIONS
;* Names for the chip registers, the constants, and the variables.
;***********************************************************************

        .EQU DIGIT_OFF   = 0x8F          ; PB0-PB3 high (digits off), PB7 high (pull-up on)
        .EQU TIMER_VALUE = 249           ; 250 counts at 16 MHz / 64 = 1 ms
		.EQU MODE        = 12            ; change to 12 or 24

        .DEF MS_LOW    = R2              ; Low byte of the millisecond counter
        .DEF MS_HIGH   = R3              ; High byte of the millisecond counter
        .DEF SCAN      = R4              ; Which digit is shown now, 0 to 3
        .DEF SECONDS   = R22             ; Seconds, 0 to 59
        .DEF MIN_TENS  = R23             ; Tens digit of minutes, 0 to 5
        .DEF MIN_ONES  = R24             ; Ones digit of minutes, 0 to 9
        .DEF HOURS     = R25             ; Hours, 0 to 23
		 

;***********************************************************************
;* INTERRUPT VECTOR TABLE
;* The chip jumps to these addresses when an event happens.
;* Each entry is one jump instruction at a fixed address.
;***********************************************************************
        .ORG 0x0000                      ; Reset vector
        JMP MAIN                         ; Go to the start of the program
        .ORG 0x0006                      ; Pin change interrupt 0 vector (PB7 button)
        JMP PCINT0_ISR                   ; Go to the button handler
        .ORG 0x0016                      ; Timer1 compare match A vector
        JMP TIMER1_COMPA_ISR             ; Go to the 1 ms timer handler
        .ORG 0x0100                      ; Program starts after the vector table

;***********************************************************************
;* MAIN PROGRAM: runs once after reset. Sets up the ports, the variables,
;*               Timer1, and the button interrupt, then turns interrupts on.
;* The main loop: It does nothing by itself. The Timer1 and
;*                button interrupts do all the work while the program waits here.
;***********************************************************************
MAIN:
        LDI R16, HIGH(RAMEND)            ; High byte of the last RAM address
        OUT SPH, R16                     ; Set stack pointer high byte
        LDI R16, LOW(RAMEND)             ; Low byte of the last RAM address
        OUT SPL, R16                     ; Set stack pointer low byte
        LDI R16, 0xFF                    ; All ones
        OUT DDRD, R16                    ; PORTD all outputs 
        LDI R16, 0x0F                    ; PB0-PB3 outputs, PB7 input
        OUT DDRB, R16                    ; Set PORTB direction
        LDI R16, DIGIT_OFF               ; Digits off, PB7 pull-up on
        OUT PORTB, R16                   ; Write PORTB
        
       
	    CLR MS_LOW                       ; Clear millisecond low byte
        CLR MS_HIGH                      ; Clear millisecond high byte
        CLR SCAN                         ; Start on digit 0
        CLR SECONDS                      ; Seconds = 0
        CLR MIN_TENS                     ; Minute tens = 0
        CLR MIN_ONES                     ; Minute ones = 0
        CLR HOURS                        ; Hours = 0 (12:00 AM)
        LDI R16, HIGH(TIMER_VALUE)       ; High byte of compare value
        STS OCR1AH, R16                  ; Write the high byte first
        LDI R16, LOW(TIMER_VALUE)        ; Low byte of compare value
        STS OCR1AL, R16                  ; Write the low byte
        LDI R16, (1<<OCF1A)              ; Compare A flag bit
        OUT TIFR1, R16                   ; Clear any old flag
        LDI R16, (1<<OCIE1A)             ; Compare A interrupt enable bit
        STS TIMSK1, R16                  ; Enable the Timer1 interrupt
        LDI R16, (1<<WGM12)|(1<<CS11)|(1<<CS10) ; CTC mode, prescaler 64
        STS TCCR1B, R16                  ; Start Timer1
        LDI R16, (1<<PCINT7)             ; PB7 pin change bit
        STS PCMSK0, R16                  ; Enable pin change on PB7
        LDI R16, (1<<PCIF0)              ; Pin change flag bit
        OUT PCIFR, R16                   ; Clear any old flag
        LDI R16, (1<<PCIE0)              ; Pin change group 0 enable bit
        STS PCICR, R16                   ; Enable the pin change interrupt
        SEI                              ; Turn on interrupts

HERE:   JMP HERE                         ; Main loop: wait here, interrupts do the work

;***********************************************************************
;* TIMER1 INTERRUPT (runs every 1 ms)
;* Save registers and work out the hour (12-hour or 24-hour form)
;* Show one digit on the display (one digit per interrupt)
;* Count milliseconds, seconds, minutes and hours
;***********************************************************************
TIMER1_COMPA_ISR:
        PUSH R16                         ; Save R16
        IN R16, SREG                     ; Read the status register
        PUSH R16                         ; Save the status register
        PUSH R17                         ; Save R17
        PUSH R18                         ; Save R18
        PUSH R19                         ; Save R19
        PUSH R20                         ; Save R20
        PUSH ZL                          ; Save Z low 
        PUSH ZH                          ; Save Z high

         
        LDI R19, 0                       ; PM flag = 0
        MOV R18, HOURS                   ; Copy hours to work on
        .IF MODE == 24                   ; Run accordin selected the mode
        RJMP HOURS_READY                 ; 24-hour: skip the conversion
        .ENDIF
       
	    CPI R18, 12                      ; Hours below 12?
        BRLO AM_HOURS                    ; Yes, it is AM
        SUBI R18, 12                     ; PM: subtract 12
        LDI R19, 1                       ; It is PM
AM_HOURS:
        TST R18                          ; Is the hour 0?
        BRNE HOURS_READY                 ; No, keep it
        LDI R18, 12                      ; 0 shows as 12
HOURS_READY:
        LDI R17, 0                       ; Hour tens = 0
DIV10:
        CPI R18, 10                      ; Remaining 10 or more?
        BRLO DIV_DONE                    ; No, division finished
        SUBI R18, 10                     ; Subtract 10
        INC R17                          ; Add one to the tens
        RJMP DIV10                       ; Repeat
DIV_DONE:                                ; R17 = hour tens, R18 = hour ones

        
        MOV R16, SCAN                    ; Copy the digit number
        CPI R16, 0                       ; Digit 0?
        BREQ SHOW_PATTERN                ; Yes, R17 already holds hour tens
        CPI R16, 1                       ; Digit 1?
        BRNE CHECK_DIGIT2                ; No, test digit 2
        MOV R17, R18                     ; Use hour ones
        RJMP SHOW_PATTERN                ; Go show it
CHECK_DIGIT2:
        CPI R16, 2                       ; Digit 2?
        BRNE DIGIT3                      ; No, it is digit 3
        MOV R17, MIN_TENS                ; Use minute tens
        RJMP SHOW_PATTERN                ; Go show it
DIGIT3:
        MOV R17, MIN_ONES                ; Use minute ones
SHOW_PATTERN:
        LDI ZH, HIGH(SEG_TABLE*2)        ; Table address high (word to byte)
        LDI ZL, LOW(SEG_TABLE*2)         ; Table address low
        ADD ZL, R17                      ; Add the digit value
        CLR R16                          ; R16 = 0
        ADC ZH, R16                      ; Add the carry to Z high
        LPM R20, Z                       ; Read the segment pattern from Flash
        MOV R16, SCAN                    ; Copy the digit number
        CPI R16, 0                       ; First digit?
        BRNE NO_DOT                      ; No dot on other digits
        SBRC R19, 0                      ; PM flag set?
        ORI R20, 0x80                    ; Yes, turn on the decimal point
NO_DOT:
        LDI R16, DIGIT_OFF               ; All digits off (no ghosting)
        OUT PORTB, R16                   ; Write PORTB
        OUT PORTD, R20                   ; Put the pattern on the segments
        MOV R16, SCAN                    ; Copy the digit number
        LDI R17, 0x8E                    ; Select digit 0 (PB0 low)
        CPI R16, 0                       ; Digit 0?
        BREQ SELECT                      ; Yes
        LDI R17, 0x8D                    ; Select digit 1 (PB1 low)
        CPI R16, 1                       ; Digit 1?
        BREQ SELECT                      ; Yes
        LDI R17, 0x8B                    ; Select digit 2 (PB2 low)
        CPI R16, 2                       ; Digit 2?
        BREQ SELECT                      ; Yes
        LDI R17, 0x87                    ; Select digit 3 (PB3 low)
SELECT:
        OUT PORTB, R17                   ; Turn on the chosen digit
        INC SCAN                         ; Next digit next time
        MOV R16, SCAN                    ; Copy it to compare
        CPI R16, 4                       ; Past digit 3?
        BRLO COUNT_TIME                  ; No
        CLR SCAN                         ; Wrap back to digit 0

       
COUNT_TIME:
        INC MS_LOW                       ; Count one millisecond
        BRNE MS_CHECK                    ; Low byte did not wrap
        INC MS_HIGH                      ; Carry into the high byte
MS_CHECK:
        MOV R16, MS_HIGH                 ; Copy high byte
        CPI R16, 3                       ; High byte below 3?
        BRLO TIMER_ISR_DONE              ; Yes, under one second
        MOV R16, MS_LOW                  ; Copy low byte
        CPI R16, 232                     ; Below 232? (3*256+232 = 1000)
        BRLO TIMER_ISR_DONE              ; Yes, under one second
        CLR MS_LOW                       ; One second passed, clear low byte
        CLR MS_HIGH                      ; Clear high byte
        INC SECONDS                      ; Add one second
        CPI SECONDS, 60                  ; 60 seconds?
        BRLO TIMER_ISR_DONE              ; No
        CLR SECONDS                      ; Seconds back to 0
        INC MIN_ONES                     ; Add one minute
        CPI MIN_ONES, 10                 ; 10 minutes?
        BRLO TIMER_ISR_DONE              ; No
        CLR MIN_ONES                     ; Minute ones back to 0
        INC MIN_TENS                     ; Add ten minutes
        CPI MIN_TENS, 6                  ; 60 minutes?
        BRLO TIMER_ISR_DONE              ; No
        CLR MIN_TENS                     ; Minute tens back to 0
        INC HOURS                        ; Add one hour
        CPI HOURS, 24                    ; 24 hours?
        BRLO TIMER_ISR_DONE              ; No
        CLR HOURS                        ; Back to midnight

       
TIMER_ISR_DONE:
        POP ZH                           ; Restore Z high
        POP ZL                           ; Restore Z low
        POP R20                          ; Restore R20
        POP R19                          ; Restore R19
        POP R18                          ; Restore R18
        POP R17                          ; Restore R17
        POP R16                          ; Get the saved status register
        OUT SREG, R16                    ; Restore the status register
        POP R16                          ; Restore R16
        RETI                             ; Return from the interrupt

;***********************************************************************
;* PB7 BUTTON INTERRUPT (pin change)
;* Runs when PB7 changes level. If the button is pressed (PB7 low),
;* the clock resets to 12:00 AM. A release does nothing.
;***********************************************************************
PCINT0_ISR:
        PUSH R16                         ; Save R16
        IN R16, SREG                     ; Read the status register
        PUSH R16                         ; Save the status register
        SBIC PINB, 7                     ; Button pressed (PB7 low)? skip the next line
        RJMP BUTTON_ISR_DONE             ; Not pressed (release edge), ignore
        CLR MS_LOW                       ; Clear millisecond low byte
        CLR MS_HIGH                      ; Clear millisecond high byte
        CLR SECONDS                      ; Seconds = 0
        CLR MIN_TENS                     ; Minute tens = 0
        CLR MIN_ONES                     ; Minute ones = 0
        CLR HOURS                        ; Hours = 0 (12:00 AM)
BUTTON_ISR_DONE:
        POP R16                          ; Get the saved status register
        OUT SREG, R16                    ; Restore the status register
        POP R16                          ; Restore R16
        RETI                             ; Return from the interrupt

;***********************************************************************
;* DATA (segment patterns in Flash)
;* Segment pattern for each digit 0 to 9. Bit 0 = segment a, .... bit 6 = g,
;* bit 7 = decimal point.
;***********************************************************************
SEG_TABLE:
        .DB 0x3F, 0x06                   ; Segment patterns for 0 and 1
        .DB 0x5B, 0x4F                   ; 2 and 3
        .DB 0x66, 0x6D                   ; 4 and 5 
        .DB 0x7D, 0x07                   ; 6 and 7
        .DB 0x7F, 0x6F                   ; 8 and 9