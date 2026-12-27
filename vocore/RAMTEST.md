# RAM test checklist

This tries a new build on the board without changing the flash. If something goes
wrong, switch the board off and on: the installed U-Boot is back.

**Don't type `erase`, `cp.linux`, `cp.uboot`, `saveenv`, `rf w` or `mdio.w` during this
test.** The first four change the flash, also from the RAM version.

Parts 1 to 5 should be fine before you flash the build. Parts 6 to 8 are optional.

## Before the test, in the installed U-Boot

Press `x` at power-on and note the results, to compare them later:

    printenv bootdelay
    mdio.r 0 2
    mdio.r 0 3
    rf r 5

## 1. Start (needed)

    loadb

Send `uboot-RAM.bin` with Kermit at 57600. This takes one to two minutes. Then:

    bootm

| Expected | If not |
|---|---|
| `Image Name: U-Boot for RAM` | Another file was loaded. |
| `Verifying Checksum ... OK` | The transfer was damaged. Load it again. |
| A second start banner | No text at all: this build doesn't start. **Don't flash it.** |
| No line with `un-recognized chip ID` | The flash chip isn't in the list. Don't flash the build. |

## 2. Key x and the boot delay (needed)

The delay runs as soon as the new banner appears. Press Enter first, then `x`.

| Expected | If not |
|---|---|
| Enter does nothing | |
| `x` opens the console | Linux starts. Switch off and on, repeat part 1 and press `x` earlier. |
| `version` shows `LeZerb`, the day of the build and `RAM version` | Another U-Boot is running. Start with part 1. |
| The delay takes 5 seconds, or the saved value | `printenv bootdelay` shows the saved value. With 1, the delay is 1 second. |

## 3. Flash chip and size limit (needed)

    help loadb
    loadb

| Expected | If not |
|---|---|
| `help loadb` lists the speeds 57600 to 500000 | The old U-Boot is running. Start with part 1. |
| `loadb` prints `max. 16449536 bytes` with the 16 MB chip | Another number means that another chip size was detected. Don't flash the build. |

Press Ctrl+C to leave `loadb`, or wait: without a transfer it must stop after 20 seconds
with `No transfer within 20 seconds`.

Optional: `printenv` shows the settings. Variables like `u_b` or `u_fs` come from settings
that the old U-Boot saved in the flash. That is no error, the README shows how to delete
them later.

## 4. Memory commands (needed)

    mw 81000000 12345678 4
    md 81000000 4

Expected: `81000000: 12345678 12345678 12345678 12345678`

## 5. Start the installed Linux (needed)

    bootm 0xBC050000

| Expected | If not |
|---|---|
| `Verifying Checksum ... OK`, then Linux starts as usual | A checksum error or a hang means that reading the flash or the new kernel address 0x81000000 doesn't work. Don't flash the build. |

U-Boot only reads the flash here. Linux itself writes its settings, as with every start.
Afterwards shut Linux down with `poweroff` if you can, switch the board off and on, and
repeat part 1 for the optional parts.

## 6. Faster `loadb` (optional)

    setenv autostart no
    loadb 230400

Set the speed in Tera Term when U-Boot asks for it (see the README), and send
`uboot-RAM.bin` again, without pressing Enter first. The console stays at the new speed.
Check the file:

    bootm

| Expected | If not |
|---|---|
| Text at the new speed is readable, the transfer ends, `Total Size` is the size of the file | The adapter or its driver doesn't support this speed. The README lists the ways out. |
| `Verifying Checksum ... OK`, then `Only checked, not started` and the console | Data was damaged at this speed. |

The same must work for the Linux image in the flash. It must not start, and the speed must
stay:

    bootm 0xBC050000

Repeat the transfer with 250000, but press Enter before you send the file. This time
`Ready for binary` must appear first. 500000 is only for adapters that support it: with a
Prolific adapter it didn't work. `autostart no` is gone after switching off, as long as you
don't use `saveenv`. If it is saved, the new U-Boot opens the console at once after its start
and doesn't start Linux, until you type `setenv autostart` and `saveenv`. The old U-Boot
ignores the setting and starts Linux.

A speed that doesn't work must not lock the console. Type this, change the terminal to the
new speed and press Enter, but don't send a file:

    loadb 125000

| Expected | If not |
|---|---|
| After 20 seconds a message at 125000 says to switch the terminal back. If you do it within 5 seconds, you see a second message at the old speed. `version` works again | Switch off and on, the console is back at 57600. |

Do the same again, but press Ctrl+C after `Ready for binary`. The first message must come at once,
the second one 5 seconds later at the old speed.

Start the RAM version once more at the higher speed. If the console isn't at that speed any
more, repeat the transfer first:

    setenv autostart
    bootm

| Expected | If not |
|---|---|
| `bootm` asks you to switch the terminal to 57600 and waits up to 20 seconds. After Enter the U-Boot for RAM starts and `x` opens its console | Switch off and on, the installed U-Boot is back. |

`version` must show `RAM version` again.

A wrong speed or address must be refused at once, with the possible values:

    loadb 460800
    loadb 81dd0001

An address alone must work. This must print `to 0x81000000` and the speed that is set
at the moment. Press Ctrl+C to leave it:

    loadb 81000000

## 7. File that is too big (optional)

Make a file of 17000000 bytes in a Windows command prompt:

    fsutil file createnew big.bin 17000000

Send it with `loadb`.

| Expected | If not |
|---|---|
| Tera Term stops, U-Boot prints `FILE TOO BIG, TRANSFER ABORTED!` | If the transfer runs on, Tera Term doesn't send the file size first. Cancel it: U-Boot would only stop it at the limit, after most of an hour. |

## 8. Hardware registers and reset (optional)

    mdio.r 0 2
    mdio.r 0 3
    rf r 5
    reset

| Expected | If not |
|---|---|
| The `mdio` values are the same as in the installed U-Boot. `rf r 5` answers with a value, too | Only these commands are affected, not the start. |
| `reset` restarts the board with the installed U-Boot. If you changed the speed with `loadb`, it first asks for 57600 and Enter | If it hangs, switch off and on. |

## What this test doesn't show

- **Writing the flash.** To try it before U-Boot itself is replaced, write a Linux image
  from the RAM version, as described in the README. This erases the installed Linux and
  its settings.
- **The start from the flash.** The code is the same, but only the first real start
  proves it.
