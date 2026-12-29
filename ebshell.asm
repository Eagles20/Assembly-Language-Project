
TITLE "Lab 8 - Add 2 Numbers"

;****************************************************************************
;* Title:     Lab 8 - Add 2 Numbers
;* Author:    Eric Bikorimana
;* Date:      10/22/2026
;* Purpose:   Ask for the user's name and two numbers, then display the sum.
;*            Check for invalid numbers and overflow. Allow the user to repeat.
;****************************************************************************

         .MODEL   small
         STACK    256

;****************************************************************************
;* Equates Section
;****************************************************************************

EOS      EQU      0                     ; End of string
maxLen   EQU      40                    ; Maximum entry string length
bell     EQU      7                     ; Bell character

;****************************************************************************
;* Data Section
;****************************************************************************

         .DATA

exCode       db   0                                      ; DOS error code

; Prompts and output messages
namePrompt   db   'Hello, my name is HAL. What is your name? ',EOS
helloMsg     db   'Hello ',EOS
periodMsg    db   '.',EOS
enter1       db   'Enter first number : ',EOS
enter2       db   'Enter second number: ',EOS
sumout       db   'The sum is         : ',EOS
addPrompt    db   'Do you want to add numbers? (Y/N): ',EOS

; Error messages
inperror     db   bell,'Invalid number -- Reenter.',EOS
sumerror     db   bell,'The sum is too large.',EOS

; Maximum unsigned 16-bit number
rangeLimit   db   '65535',EOS

; Input and output buffers
nameBuffer   db   maxLen dup (?)                       ; User's name
buffer       db   maxLen dup (?)                       ; Number input/output

; Numeric variables
number1      dw   0                                    ; First number
number2      dw   0                                    ; Second number
sum          dw   0                                    ; Calculated sum

;****************************************************************************
;* Code Section
;****************************************************************************

         .CODE

;****************************************************************************
;* External procedures from STRINGS.OBJ & STRIO.OBJ
;****************************************************************************

         EXTRN    StrLength:proc, StrRead:proc
         EXTRN    StrWrite:proc, NewLine:proc

;****************************************************************************
;* External procedures from BINASC.OBJ
;****************************************************************************

         EXTRN    BinToAscHex:proc, SBinToAscDec:proc, BinToAscDec:proc
         EXTRN    BinToAscBin:proc, AscToBin:proc

;****************************************************************************
;* Main entry point of program.
;****************************************************************************

Start:
         mov     ax, @data              ; Initi alize DS to address
         mov     ds, ax                 ; of data segment
         mov     es, ax                 ; Make ES = DS

;****************************************************************************
;* Ask for the user's name.
;****************************************************************************

         call    NewLine                ; Start a new display line
         mov     di, OFFSET namePrompt  ; Display the name prompt
         call    StrWrite               ; Write the prompt

         mov     di, OFFSET nameBuffer  ; Point to the name buffer
         mov     cx, maxLen             ; Maximum input length
         call    StrRead                ; Read the user's name

         call    NewLine                ; Move to the next line
         mov     di, OFFSET helloMsg    ; Display the greeting
         call    StrWrite               ; Write "Hello "

         mov     di, OFFSET nameBuffer  ; Point to the entered name
         call    StrWrite               ; Display the name

         mov     di, OFFSET periodMsg   ; Point to the period
         call    StrWrite               ; Display the period
         call    NewLine                ; Move to the next line

;****************************************************************************
;* Ask whether the user wants to add numbers.
;****************************************************************************

AskToAdd:
         mov     di, OFFSET addPrompt   ; Display the add-numbers question
         call    StrWrite               ; Write the question

         mov     ah, 01h                ; DOS function: read a key with echo
         int     21h                    ; Read the user's answer into AL

         push    ax                     ; Save the answer
         call    NewLine                ; Move to the next line
         pop     ax                     ; Restore the answer

         cmp     al, 'Y'                ; Check uppercase Y
         je      First                  ; Start entering numbers

         cmp     al, 'y'                ; Check lowercase y
         je      First                  ; Start entering numbers

         cmp     al, 'N'                ; Check uppercase N
         jne     CheckLowerN            ; If not N, check lowercase n
         jmp     Done                   ; Exit the program

CheckLowerN:
         cmp     al, 'n'                ; Check lowercase n
         jne     InvalidAnswer          ; If not n, check invalid answer
         jmp     Done                   ; Exit the program

InvalidAnswer:
         jmp     AskToAdd               ; Ask again for an invalid answer

;****************************************************************************
;* Get the first number.
;****************************************************************************

First:
         call    NewLine                ; Start a new display line
         mov     di, OFFSET enter1      ; Display the first-number prompt
         call    StrWrite               ; Write the prompt

         mov     di, OFFSET buffer      ; Buffer will get user's entry
         mov     cx, maxLen             ; Maximum input length
         call    StrRead                ; Read the first number

         mov     di, OFFSET buffer      ; Point to the entered number
         call    CheckNumber            ; Check digits and number range
         jnc     FirstValid             ; Continue if the number is valid

         call    NewLine                ; Move to the next line
         mov     di, OFFSET inperror    ; Display the error message
         call    StrWrite               ; Write the error
         jmp     First                  ; Let the user try again

FirstValid:
         mov     di, OFFSET buffer      ; Point to the input string
         call    AscToBin               ; Convert the number to binary
         mov     number1, ax            ; Save the first number

;****************************************************************************
;* Get the second number.
;****************************************************************************

Second:
         call    NewLine                ; Start a new display line
         mov     di, OFFSET enter2      ; Display the second-number prompt
         call    StrWrite               ; Write the prompt

         mov     di, OFFSET buffer      ; Buffer will get user's entry
         mov     cx, maxLen             ; Maximum input length
         call    StrRead                ; Read the second number

         mov     di, OFFSET buffer      ; Point to the entered number
         call    CheckNumber            ; Check digits and number range
         jnc     SecondValid            ; Continue if the number is valid

         call    NewLine                ; Move to the next line
         mov     di, OFFSET inperror    ; Display the error message
         call    StrWrite               ; Write the error
         jmp     Second                 ; Let the user try again

SecondValid:
         mov     di, OFFSET buffer      ; Point to the input string
         call    AscToBin               ; Convert the number to binary
         mov     number2, ax            ; Save the second number

;****************************************************************************
;* Calculate the sum and print it out.
;****************************************************************************

GetSum:
         call    NewLine                ; Start a new display line
         mov     ax, number1            ; Put the first number into AX
         add     ax, number2            ; Add the second number to AX
         jc      TooBig                 ; Carry means the sum is too large

         mov     sum, ax                ; Save the calculated sum

         mov     di, OFFSET sumout      ; Display the sum label
         call    StrWrite               ; Write the output label

         mov     di, OFFSET buffer      ; Point to the output buffer
         mov     ax, sum                ; Number argument for BinToAscDec
         mov     cx, 1                  ; Request decimal conversion
         call    BinToAscDec            ; Convert the sum to decimal text
         call    StrWrite               ; Display the converted sum
         call    NewLine                ; Move to the next line

         jmp     AskToAdd               ; Ask whether to add numbers again

;****************************************************************************
;* Print an error message if the sum is too large.
;****************************************************************************

TooBig:
         mov     di, OFFSET sumerror    ; Point to the overflow message
         call    StrWrite               ; Display the error message
         call    NewLine                ; Move to the next line
         jmp     AskToAdd               ; Ask whether to try another sum

;****************************************************************************
;* End of Program.
;****************************************************************************

Done:
         call    NewLine                ; Start a new display line
         call    NewLine                ; Leave a blank line

;****************************************************************************
;* Program termination code.
;****************************************************************************

         mov     ah, 04Ch               ; DOS function: Exit program
         mov     al, exCode             ; Return exit code value
         int     21h                    ; Call DOS. Terminate program

;****************************************************************************
;* CheckNumber procedure.
;* Checks for digits and a value from 0 through 65535.
;* Input:  DI = address of the input string
;* Output: CF = 0 if valid, CF = 1 if invalid
;****************************************************************************

CheckNumber:
         push    cx                     ; Save CX
         push    si                     ; Save SI
         push    di                     ; Save DI

         mov     si, di                 ; SI points to the input string

         cmp     byte ptr [si], EOS     ; Is the input empty?
         je      CheckBad               ; Empty input is invalid

;****************************************************************************
;* Check that every character is a digit.
;****************************************************************************

CheckDigit:
         mov     al, [si]               ; Read the current character
         cmp     al, EOS                ; Is it the end of the string?
         je      CheckZeros             ; If yes, check the number's length

         cmp     al, '0'                ; Is the character below zero?
         jb      CheckBad               ; Reject characters below '0'

         cmp     al, '9'                ; Is the character above nine?
         ja      CheckBad               ; Reject characters above '9'

         inc     si                     ; Move to the next character
         jmp     CheckDigit             ; Check the next character

;****************************************************************************
;* Skip leading zeros and check the number's length.
;****************************************************************************

CheckZeros:
         cmp     byte ptr [di], '0'     ; Is this character a zero?
         jne     CheckLength            ; Stop skipping at first nonzero
         inc     di                     ; Skip this leading zero
         jmp     CheckZeros             ; Check the next character

CheckLength:
         mov     cx, si                 ; CX = end address of the string
         sub     cx, di                 ; CX = number of significant digits

         cmp     cx, 5                  ; Compare with five digits
         ja      CheckBad               ; More than five digits is too large
         jb      CheckGood              ; Fewer than five digits is valid

;****************************************************************************
;* Compare a five-digit number with 65535.
;****************************************************************************

         mov     si, di                 ; Point to the first significant digit
         lea     di, rangeLimit         ; Point to the string "65535"
         cld                            ; Compare from left to right
         repe    cmpsb                  ; Compare the five characters
         ja      CheckBad               ; Reject a number greater than 65535

;****************************************************************************
;* Return the validation result.
;****************************************************************************

CheckGood:
         clc                            ; Clear carry: number is valid
         jmp     CheckDone              ; Return to the caller

CheckBad:
         stc                            ; Set carry: number is invalid

CheckDone:
         pop     di                     ; Restore DI
         pop     si                     ; Restore SI
         pop     cx                     ; Restore CX
         ret                            ; Return to the caller

         END     Start                  ; End of program / entry point
