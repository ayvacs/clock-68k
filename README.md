# clock-68k

This assembly program implements a 24-hour digital clock and stepwatch using the Easy68K simulator and its hardware 7-segment display.

The clock displays the current system time in `HH-MM-SS` format and uses hardware interrupts to update the time continuously.

## Setup

1. Open Easy68K.
2. Open the clock source file (`CLOCK68K.X68`).
3. Assemble the program using the assembler.
4. Run the program.
5. The Easy68K hardware window should open automatically.
6. The 7-segment display will initialize using the computer's current system time.

After running the program, configure the Auto-Interval interface in the hardware window:

1. Select **IRQ 6** from the Auto-Interval dropdown menu.
2. Set the timer delay to **16 milliseconds**.
3. Enable interrupt level 6 by checking the checkbox beneath the level 6 push button.

Once enabled, the clock will begin updating automatically. The clock uses all eight available 7-segment displays to display the time. For example, `11-37-27` represents 11 hours, 37 minutes, and 27 seconds.

To reset the clock, allowing it to act as a stopwatch, click the level 7 push button to trigger a Level 7 interrupt, resetting the clock to zero.

## Calibration

The simulator's interrupt timing may not perfectly match real-world time. To improve synchronization:

1. Reset the clock and allow it to run for exactly 180 seconds of real world time.
2. Record the time displayed by the simulator in seconds.
3. Calculate the calibration factor:

   `Calibration = Simulator Time / 180`

4. Calculate the new interrupt counter:

   `New Counter = 60 × Calibration`

5. Replace the original counter value of 60 with the calculated value throughout the program.

This adjustment helps compensate for differences between simulator timing and actual elapsed time.
