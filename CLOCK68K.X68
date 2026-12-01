*-----------------------------------------------------------
* Title      : CLOCK68K
* Written by : ayvacs
* Date       : 12/1/2026
* Description: A clock and stopwatch written in Motorola
*              68000 Assembly, featuring interrupts and
*              memory-mapped I/O
*-----------------------------------------------------------

             org     $1000

display      equ     $e00000
tick_count   equ     60

HH           dc.b    00
MM           dc.b    00
SS           dc.b    00
COUNT        dc.b    tick_count

CONVERT      dc.b    $3f,$06,$5b,$4f,$66
             dc.b    $6d,$7d,$07,$7f,$6f
LINE         dc.b    $40
             dc.b    0

START:       move.l  #ISR6,$78
             move.l  #ISR7,$7c
             lea     display,a1
             lea     CONVERT,a2
             moveq   #32,d0
             trap    #15
             clr.l   d0

CLEAR_DISP:  move.b  #0,(a1,d0)
             addq.l  #2,d0
             cmp.l   #16,d0
             bne     CLEAR_DISP
             move.b  LINE,$4(a1)
             move.b  LINE,$a(a1)
             moveq   #8,d0
             trap    #15
             divu.w  #100,d1
             move.w  d1,d2
             divu.w  #60,d2
             swap    d2
             move.b  d2,SS
             swap    d2
             move.w  d2,d3
             divu.w  #60,d3
             swap    d3
             move.b  d3,MM
             swap    d3
             move.b  d3,HH

MAIN:        clr.l   d0
             clr.l   d1
             move.b  SS,d0
             divu.w  #10,d0
             move.w  d0,d1
             swap    d0
             move.b  (a2,d1.w),$c(a1)
             move.b  (a2,d0.w),$e(a1)
             clr.l   d0
             clr.l   d1
             move.b  MM,d0
             divu.w  #10,d0
             move.w  d0,d1
             swap    d0
             move.b  (a2,d1.w),$6(a1)
             move.b  (a2,d0.w),$8(a1)
             clr.l   d0
             clr.l   d1
             move.b  HH,d0
             divu.w  #10,d0
             move.w  d0,d1
             swap    d0
             move.b  (a2,d1.w),(a1)
             move.b  (a2,d0.w),$2(a1)
             bra     MAIN

ISR6:        ori.w   #$0700,sr
             movem.l d0-d1/a0-a1,-(a7)
             andi.w  #$feff,sr
             sub.b   #1,COUNT
             bne     EXIT_ISR
             move.b  #tick_count,COUNT

UPDATE_SS:   add.b   #1,SS
             move.b  SS,d0
             cmp.b   #60,d0
             beq     UPDATE_MM
             bra     EXIT_ISR

UPDATE_MM:   add.b   #1,MM
             move.b  #0,SS
             move.b  MM,d0
             cmp.b   #60,d0
             beq     UPDATE_HH
             bra     EXIT_ISR

UPDATE_HH:   add.b   #1,HH
             move.b  #0,MM
             move.b  HH,d0
             cmp.b   #24,d0
             beq     RESET_CLOCK
             bra     EXIT_ISR

RESET_CLOCK: move.b  #0,HH
             move.b  #0,MM
             move.b  #0,SS

EXIT_ISR:    movem.l (a7)+,d0-d1/a0-a1
             rte

ISR7:        move.b  #0,HH
             move.b  #0,MM
             move.b  #0,SS
             move.b  #tick_count,COUNT
             rte
             end     START

*~Font name~Courier New~
*~Font size~12~
*~Tab type~1~
*~Tab size~4~
