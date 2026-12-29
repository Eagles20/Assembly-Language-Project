# ⏱️ My Assembly Language Work

**From DOS text programs to a digital clock, one instruction at a time.**

This is my lab work and clock project in two kinds of assembly: **x86** (16-bit DOS programs with TASM) and **AVR** (ATmega328PB microcontroller programs).

![AVR](https://img.shields.io/badge/AVR-ATmega328PB-blue) ![x86](https://img.shields.io/badge/x86-TASM%20%2B%20DOSBox-green) ![Language](https://img.shields.io/badge/language-Assembly-orange)

## ⭐ My clock project

A four-digit clock on 7-segment displays.

- **12-hour or 24-hour mode** (`MODE = 12` or `MODE = 24`)
- In 12-hour mode, a decimal point on the first digit means **PM**
- A **Timer1 interrupt** every 1 ms keeps time and scans one digit
- The **PB7 button** resets the time to 12:00 AM
- The main loop does nothing: interrupts do all the work

```mermaid
flowchart LR
    T[Timer1: every 1 ms] --> C[Count time]
    T --> D[Refresh one digit]
    B[PB7 button] --> R[Reset to 12:00 AM]
    R --> C
    C --> D
```

📂 [View the clock code](Final%20Project/Final%20Project/ebClock.asm) · [Earlier 12-hour version](practice/practice/main.asm)

## 💻 x86 programs

| Program | What it does |
|---------|--------------|
| [Add two numbers](ebshell.asm) | Greets the user by name, checks the input, adds two numbers and reports overflow |
| [Letter frequency](ebfshell.asm) | Counts each letter A-Z in a string and shows a two-column table |

## 🔢 Microcontroller lab work

| Program | What it does |
|---------|--------------|
| [7-segment basics](Lab_10%20Segment/Lab_10%20Segment/lab10ebikorimana.asm) | Shows digits with direct patterns, a lookup table and display scanning |
| [All-in-one display demo](Lab10/Lab10/main.asm) | Runs the display steps in order, ending with a 00-59 counter |
| [Seconds counter with Timer1](activity%205/activity%205/main.asm) | Counts 00-59 and watches the button |
| [Counter, LED and button](AssemblerApplication1/AssemblerApplication1/main.asm) | The LED blinks while the count runs, and a press keeps the LED on for about 3 seconds |
| [Button interrupt](EBLab11_11/EBLab11_11/Lab11_EB.asm) | Each press of the button turns the LED on or off |
| [Interrupts and timers](Lab%2011%20Interrupt/Lab%2011%20Interrupt/bklab11.asm) | Compares a pin change interrupt, timer polling and a timer interrupt |

## 🔌 Hardware

| Part | Connection |
|------|------------|
| Segments A-G and decimal point | PD0-PD7 |
| Digit select (common cathode, on when low) | PB0-PB1 for two digits, PB0-PB3 for the clock |
| LED | PB5 |
| Button (active low) | PB7 |
| Clock speed | 16 MHz |

## 🛠️ How to run

**AVR programs:** open the `.asm` file in an assembler project in Microchip Studio, build it, and program the board.

**x86 programs:** assemble with `TASM`, link with `TLINK`, and run in DOSBox. They also need helper library files for text and number input, which are not included here.

## 💡 What I practiced

`Registers` · `Memory` · `Stack` · `Ports` · `Timers` · `Interrupts` · `Debugging`

