*-----------------------------------------------------------
* Title      : CLOCK68K
* Written by : ayvacs
* Date       : 12/1/2026
* Description: A clock and stopwatch written in Motorola
*              68000 Assembly, featuring interrupts and
*              memory-mapped I/O
*-----------------------------------------------------------

             org     $1000

display      equ     $e00000    ; Base address of the memory-mapped
                                ; 7-segment display (even bytes $E00000-$E0000E)
tick_count   equ     60         ; Number of Level 6 timer interrupts per second (60 Hz)
HH           dc.b    00         ; Current hours value (0-23)
MM           dc.b    00         ; Current minutes value (0-59)
SS           dc.b    00         ; Current seconds value (0-59)
COUNT        dc.b    tick_count ; Down-counter tracking remaining 60 Hz ticks in the current second
LINE         dc.b    $40        ; 7-segment bitmask for '-' separator (segment g)
             dc.b    0          ; Padding byte to word-align the following instruction

* Lookup table of 7-segment display bitmasks for digits 0-9
CONVERT      dc.b    $3f,$06,$5b,$4f,$66 ; 0, 1, 2, 3, 4
             dc.b    $6d,$7d,$07,$7f,$6f ; 5, 6, 7, 8, 9

*-----------------------------------------------------------
* Name         : START
* Effect       : Installs interrupt vectors, opens the hardware
*                display window, clears the 7-segment display,
*                draws '-' separators, and initializes HH/MM/SS
*                from the system clock.
* Input        : None
* Output       : a1 = display base address ($E00000)
*                a2 = CONVERT lookup table address
*                HH, MM, SS initialized to current time
* Precondition : None
* Postcondition: Interrupt vectors $78 and $7C are set, display
*                shows '-' separators, and execution falls into MAIN.
*-----------------------------------------------------------
START:       move.l  #ISR6,$78           ; Install ISR6 at Level 6 autovector ($78)
             move.l  #ISR7,$7c           ; Install ISR7 at Level 7 autovector ($7C)
             lea     display,a1          ; a1 points to 7-segment display base
             lea     CONVERT,a2          ; a2 points to digit-to-7seg table
             moveq   #32,d0              ; Trap #15 task 32: show hardware window
             trap    #15
             clr.l   d0                  ; Initialize loop byte offset to 0

* Clear all 8 7-segment digits ($E00000 to $E0000E, step 2)
CLEAR_DISP:  move.b  #0,(a1,d0)          ; Blank 7-segment digit at offset d0
             addq.l  #2,d0               ; Advance to next even-byte digit address
             cmp.l   #16,d0              ; Past the 8th digit (offset 16)?
             bne     CLEAR_DISP
             move.b  LINE,$4(a1)         ; Draw '-' between HH and MM (digit 2)
             move.b  LINE,$a(a1)         ; Draw '-' between MM and SS (digit 5)
             moveq   #8,d0               ; Trap #15 task 8: get time in 1/100s since midnight
             trap    #15                 ; d1.l = hundredths of a second
             divu.w  #100,d1             ; d1.w = total seconds, upper word = remainder
             move.w  d1,d2
             divu.w  #60,d2              ; d2.w = total minutes, upper word = SS
             swap    d2                  ; Move remainder (SS) into low word
             move.b  d2,SS
             swap    d2                  ; Restore total minutes into low word
             move.w  d2,d3
             divu.w  #60,d3              ; d3.w = HH, upper word = MM
             swap    d3                  ; Move remainder (MM) into low word
             move.b  d3,MM
             swap    d3                  ; Move quotient (HH) into low word
             move.b  d3,HH

*-----------------------------------------------------------
* Name         : MAIN
* Effect       : Continuously reads SS, MM, and HH, splits each
*                into tens and ones digits, and writes their
*                7-segment patterns to the display.
* Input        : a1 = display base address ($E00000)
*                a2 = CONVERT lookup table address
*                HH, MM, SS = current time values
* Output       : Updates 7-segment digits at (a1), $2(a1), $6(a1),
*                $8(a1), $c(a1), and $e(a1)
* Precondition : a1 and a2 are initialized by START
* Postcondition: Infinite loop; continuously refreshes the display.
*-----------------------------------------------------------
MAIN:        clr.l   d0                  ; Clear d0 before byte load & 32-bit divu
             clr.l   d1
             move.b  SS,d0
             divu.w  #10,d0              ; d0.w = SS / 10 (tens), upper word = SS % 10 (ones)
             move.w  d0,d1               ; Save tens digit in d1.w
             swap    d0                  ; Move ones digit into d0.w
             move.b  (a2,d1.w),$c(a1)    ; Write SS tens digit to display pos 6
             move.b  (a2,d0.w),$e(a1)    ; Write SS ones digit to display pos 7
             clr.l   d0                  ; Clear d0 before byte load & 32-bit divu
             clr.l   d1
             move.b  MM,d0
             divu.w  #10,d0              ; d0.w = MM / 10 (tens), upper word = MM % 10 (ones)
             move.w  d0,d1               ; Save tens digit in d1.w
             swap    d0                  ; Move ones digit into d0.w
             move.b  (a2,d1.w),$6(a1)    ; Write MM tens digit to display pos 3
             move.b  (a2,d0.w),$8(a1)    ; Write MM ones digit to display pos 4
             clr.l   d0                  ; Clear d0 before byte load & 32-bit divu
             clr.l   d1
             move.b  HH,d0
             divu.w  #10,d0              ; d0.w = HH / 10 (tens), upper word = HH % 10 (ones)
             move.w  d0,d1               ; Save tens digit in d1.w
             swap    d0                  ; Move ones digit into d0.w
             move.b  (a2,d1.w),(a1)      ; Write HH tens digit to display pos 0
             move.b  (a2,d0.w),$2(a1)    ; Write HH ones digit to display pos 1
             bra     MAIN

*-----------------------------------------------------------
* Name         : ISR6
* Effect       : Level 6 interrupt service routine (60 Hz tick).
*                Decrements COUNT; once 60 ticks elapse, reloads
*                COUNT and increments SS -> MM -> HH with
*                24-hour rollover.
* Input        : COUNT, SS, MM, HH
* Output       : Updated COUNT, SS, MM, HH
* Precondition : Triggered by Level 6 autovector interrupt ($78)
* Postcondition: Registers d0-d1/a0-a1 restored; returns via rte.
*-----------------------------------------------------------
ISR6:        ori.w   #$0700,sr           ; Mask all maskable interrupts (level 7)
             movem.l d0-d1/a0-a1,-(a7)   ; Save working registers on stack
             andi.w  #$feff,sr           ; Lower interrupt mask to level 6 (allow NMI)
             sub.b   #1,COUNT            ; Decrement 60 Hz tick counter
             bne     EXIT_ISR            ; Exit if 1 second has not elapsed yet
             move.b  #tick_count,COUNT   ; Reload tick counter for next second

UPDATE_SS:   add.b   #1,SS               ; Increment seconds
             move.b  SS,d0
             cmp.b   #60,d0              ; Reached 60 seconds?
             beq     UPDATE_MM
             bra     EXIT_ISR

UPDATE_MM:   add.b   #1,MM               ; Increment minutes and wrap seconds
             move.b  #0,SS
             move.b  MM,d0
             cmp.b   #60,d0              ; Reached 60 minutes?
             beq     UPDATE_HH
             bra     EXIT_ISR

UPDATE_HH:   add.b   #1,HH               ; Increment hours and wrap minutes
             move.b  #0,MM
             move.b  HH,d0
             cmp.b   #24,d0              ; Reached 24 hours?
             beq     RESET_CLOCK
             bra     EXIT_ISR

RESET_CLOCK: move.b  #0,HH               ; Wrap clock to 00:00:00
             move.b  #0,MM
             move.b  #0,SS

EXIT_ISR:    movem.l (a7)+,d0-d1/a0-a1   ; Restore working registers from stack
             rte

*-----------------------------------------------------------
* Name         : ISR7
* Effect       : Level 7 interrupt service routine (NMI/reset).
*                Resets the clock to 00:00:00 and reloads COUNT.
* Input        : None
* Output       : HH = 0, MM = 0, SS = 0, COUNT = tick_count
* Precondition : Triggered by Level 7 autovector interrupt ($7C)
* Postcondition: Clock is zeroed and execution returns via rte.
*-----------------------------------------------------------
ISR7:        move.b  #0,HH
             move.b  #0,MM
             move.b  #0,SS
             move.b  #tick_count,COUNT   ; Reset tick counter to full second
             rte
             end     START

*~Font name~Courier New~
*~Font size~12~
*~Tab type~1~
*~Tab size~4~