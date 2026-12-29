
TITLE "Lab 9 - Frequency Count"       
;****************************************************************************
;* Title:     Lab 9 - Frequency Count
;* Author:    Eric Bikorimana
;* Date:      10/28/2026  10:00PM
;* Modified:  10/29/2026  6:00PM
;* Purpose:   Count how many times each letter A-Z appears in a string.
;*            Display A-M on the left and N-Z on the right.
;****************************************************************************

.MODEL small
.STACK 256                           

;****************************************************************************
;* Equates Section
;****************************************************************************

EOS      EQU      0                  ; Mark the end of a string
maxLen   EQU      254                ; Maximum number of input characters
bell     EQU      7                  ; bell character 

;****************************************************************************
;* Data Section
;****************************************************************************

.DATA                                

exCode       db   0    
             

; Prompts and output messages

inputPrompt  db   'Please enter a string of characters:', EOS
                                     ; Ask the user to enter a string

enteredMsg   db   'The entered string is:', EOS
                                     ; Label the echoed input string

tableTitle   db   'Frequency table', EOS
                                     ; Title displayed above the table

tableHeader  db   ' Character       Frequency       Character       Frequency', EOS
                                     ; Display the four table column headings

tableLine    db   ' ---------       ---------       ---------       ---------', EOS
                                     ; Display lines below the headings

againPrompt  db   'Do you wish to process another string (Y/N) ? ', EOS
                                     ; Ask whether to process another string

inperror     db   bell, 'Please enter Y or N.', EOS
                                     ; Display an error for an invalid answer

; Input string and frequency table

aString      db   255 DUP (?)        ; Reserve space for the input string
fTable       db   26 DUP (?)         ; Reserve 26 counters for letters A-Z

; Output variables

lineBuffer   db   60 DUP (?)         ; Reserve space for one table row
rowIndex     db   0                  ; Store the current table row number

;****************************************************************************
;* Code Section
;****************************************************************************

         .CODE

;*****************************************************************************
;* External Procedures from STRINGS.OBJ & STRIO.OBJ
;*****************************************************************************                                
		 
		 EXTRN StrRead:proc
         EXTRN StrWrite:proc
		 EXTRN NewLine:proc
                  
;****************************************************************************
;* Main entry point
;****************************************************************************

Start:
         mov     ax, @data            ; Load the data segment address into AX
         mov     ds, ax               ; Initialize the data segment register
         mov     es, ax               ; Initialize the extra segment register
         cld                          ; Make string operations move forward

;****************************************************************************
;* Ask the user to enter a string
;****************************************************************************

InputString:
         call    NewLine              ; Move to a new line
         mov     di, OFFSET inputPrompt
                                      ; Get the address of the input prompt
         call    StrWrite             ; Display the input prompt
         call    NewLine              ; Move to the next line

         mov     di, OFFSET aString   ; Get the address of the input buffer
         mov     cx, maxLen           ; Set the maximum input length
         call    StrRead              ; Read the user's string

;****************************************************************************
;* Clear all 26 frequency counters
;****************************************************************************

         mov     di, 0                ; Start at counter zero

ZeroLoop:
         mov     fTable[di], 0        ; Set the current counter to zero
         inc     di                   ; Move to the next counter
         cmp     di, 26               ; Check whether all counters are cleared
         jb      ZeroLoop             ; Repeat if fewer than 26 are cleared

;****************************************************************************
;* Display the string entered by the user
;****************************************************************************

         call    NewLine              ; Move to a new line
         mov     di, OFFSET enteredMsg
                                      ; Get the address of the message
         call    StrWrite             ; Display the message
         call    NewLine              ; Move to the next line

         mov     di, OFFSET aString   ; Get the address of the input string
         call    StrWrite             ; Display the string entered by the user
         call    NewLine              ; Move to the next line

;****************************************************************************
;* Process the input string
;****************************************************************************

         mov     si, 0                ; Start at the first character

ProcessLoop:
         mov     al, aString[si]      ; Read the current character into AL
         cmp     al, EOS              ; Check for the end of the string
         jne     CheckLetter          ; Continue if it is not the end
         jmp     PrintTable           ; Otherwise, display the table

;****************************************************************************
;* Check whether the character is lowercase
;****************************************************************************

CheckLetter:
         cmp     al, 'a'              ; Check whether the character is below a
         jb      CheckUpper           ; If so, check uppercase letters
         cmp     al, 'z'              ; Check whether the character is above z
         ja      NextCharacter        ; Ignore it if it is above z

         sub     al, 20h              ; Convert lowercase to uppercase
         jmp     CountLetter          ; Continue to count the letter

;****************************************************************************
;* Check whether the character is uppercase
;****************************************************************************

CheckUpper:
         cmp     al, 'A'              ; Check whether the character is below A
         jb      NextCharacter        ; Ignore it if it is below A
         cmp     al, 'Z'              ; Check whether the character is above Z
         ja      NextCharacter        ; Ignore it if it is above Z

;****************************************************************************
;* Count the letter
;****************************************************************************

CountLetter:
         sub     al, 'A'              ; Convert A-Z into indexes 0-25
         mov     ah, 0                ; Clear AH so AX holds the index
         mov     di, ax               ; Copy the index into DI
         inc     fTable[di]           ; Increase the frequency counter

NextCharacter:
         inc     si                   ; Move to the next character
         jmp     ProcessLoop          ; Process the next character

;****************************************************************************
;* Display the frequency table headings
;****************************************************************************

PrintTable:
         call    NewLine              ; Move to a new line
         mov     di, OFFSET tableTitle
                                      ; Get the address of the table title
         call    StrWrite             ; Display the table title
         call    NewLine              ; Move to the next line
         call    NewLine              ; Leave a blank line

         mov     di, OFFSET tableHeader
                                      ; Get the address of the column headings
         call    StrWrite             ; Display the column headings
         call    NewLine              ; Move to the next line

         mov     di, OFFSET tableLine ; Get the address of the separator line
         call    StrWrite             ; Display the separator line
         call    NewLine              ; Move to the first table row

;****************************************************************************
;* Print A-M on the left and N-Z on the right
;****************************************************************************

         mov     rowIndex, 0          ; Start with A on the left and N on the right

PrintLoop:

;****************************************************************************
;* Fill the output buffer with spaces
;****************************************************************************

         mov     di, OFFSET lineBuffer
                                      ; Get the address of the output buffer
         mov     al, ' '              ; Load a space character
         mov     cx, 59               ; Set the number of spaces to write
         rep     stosb                ; Fill the buffer with spaces
         mov     byte ptr lineBuffer[59], EOS
                                      ; Mark the end of the output string

;****************************************************************************
;* Prepare the left character: A-M
;****************************************************************************

         mov     al, rowIndex         ; Get the current row number
         add     al, 'A'              ; Convert the row number into a letter
         mov     lineBuffer[1], al    ; Store the letter in the left column

;****************************************************************************
;* Prepare the left frequency
;****************************************************************************

         xor     bx, bx               ; Clear BX
         mov     bl, rowIndex         ; Copy the row number into BL
         mov     al, fTable[bx]       ; Get the frequency of the left letter
         mov     ah, 0                ; Clear AH before division
         mov     bl, 10               ; Set the divisor to ten
         div     bl                   ; AL gets tens and AH gets ones

         add     al, '0'              ; Convert the tens digit to ASCII
         mov     lineBuffer[18], al   ; Store the tens digit

         mov     al, ah               ; Move the ones digit into AL
         add     al, '0'              ; Convert the ones digit to ASCII
         mov     lineBuffer[19], al   ; Store the ones digit

;****************************************************************************
;* Prepare the right character: N-Z
;****************************************************************************

         mov     al, rowIndex         ; Get the current row number
         add     al, 13               ; Move from A-M indexes to N-Z indexes
         add     al, 'A'              ; Convert the index into a letter
         mov     lineBuffer[34], al   ; Store the letter in the right column

;****************************************************************************
;* Prepare the right frequency
;****************************************************************************

         xor     bx, bx               ; Clear BX
         mov     bl, rowIndex         ; Copy the row number into BL
         add     bx, 13               ; Get the index for the right letter
         mov     al, fTable[bx]       ; Get the frequency of the right letter
         mov     ah, 0                ; Clear AH before division
         mov     bl, 10               ; Set the divisor to ten
         div     bl                   ; AL gets tens and AH gets ones

         add     al, '0'              ; Convert the tens digit to ASCII
         mov     lineBuffer[50], al   ; Store the tens digit

         mov     al, ah               ; Move the ones digit into AL
         add     al, '0'              ; Convert the ones digit to ASCII
         mov     lineBuffer[51], al   ; Store the ones digit

;****************************************************************************
;* Display the completed row
;****************************************************************************

         mov     di, OFFSET lineBuffer
                                      ; Get the address of the completed row
         call    StrWrite             ; Display the row
         call    NewLine              ; Move to the next row

         inc     rowIndex             ; Increase the row number
         cmp     rowIndex, 13         ; Check whether 13 rows were printed
         jae     TableFinished        ; Stop after printing M and Z
         jmp     PrintLoop            ; Otherwise, print the next row

TableFinished:

;****************************************************************************
;* Ask whether the user wants to process another string
;****************************************************************************

AskAgain:
         call    NewLine              ; Move to a new line
         mov     di, OFFSET againPrompt
                                      ; Get the address of the repeat prompt
         call    StrWrite             ; Display the question

         mov     ah, 01h              ; Select DOS keyboard input function
         int     21h                  ; Read one character into AL

         push    ax                   ; Save the answer
         call    NewLine              ; Move to the next line
         pop     ax                   ; Restore the answer

         cmp     al, 'Y'              ; Check for uppercase Y
         jne     CheckLowerY          ; Check lowercase y if not Y
         jmp     InputString          ; Start processing another string

CheckLowerY:
         cmp     al, 'y'              ; Check for lowercase y
         jne     CheckUpperN          ; Check uppercase N if not y
         jmp     InputString          ; Start processing another string

CheckUpperN:
         cmp     al, 'N'              ; Check for uppercase N
         jne     CheckLowerN          ; Check lowercase n if not N
         jmp     Done                 ; End the program

CheckLowerN:
         cmp     al, 'n'              ; Check for lowercase n
         jne     InvalidAnswer        ; Handle any other answer
         jmp     Done                 ; End the program

;****************************************************************************
;* Handle an invalid answer
;****************************************************************************

InvalidAnswer:
         mov     di, OFFSET inperror  ; Get the address of the error message
         call    StrWrite             ; Display the error message
         jmp     AskAgain             ; Ask the question again

;****************************************************************************
;* Program termination
;****************************************************************************

Done:
         call    NewLine              ; Move to a new line
         mov     ah, 4Ch              ; Select DOS program-exit function
         mov     al, exCode           ; Load the exit code
         int     21h                  ; Exit the program

         END     Start                ; Mark the program entry point
