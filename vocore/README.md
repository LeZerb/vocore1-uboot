# VoCore 1 U-Boot (RT5350)

The source in this repository builds a U-Boot for the VoCore 1. It is based on the
original one, with support for the 16 MB flash chip W25Q128BV and several fixes.

## Which U-Boot is on the board?

Press `x` right after power-on and type:

    version

| Output of `version` | The board has | Continue with |
|---|---|---|
| only `U-Boot for VoCore`, no `Version:` line | the **old** U-Boot | [The board has the old U-Boot](#the-board-has-the-old-u-boot) |
| a `Version:` line with `LeZerb`, the day of the build, and `flash version` or `RAM version` | the **new** U-Boot, built from this source | [The board has the new U-Boot](#the-board-has-the-new-u-boot) |

### The board has the OLD U-Boot

**Recommended:** start the new U-Boot from RAM and let it write itself to the flash.

1. Load `uboot-RAM.bin` and start it, as described in
   [Starting U-Boot from RAM](#starting-u-boot-from-ram). Test it there.
2. Without switching the board off, load `uboot-mtd0.bin` and follow the
   [update steps](#updating).

> **⚠️ Never write `uboot-RAM.bin` to the flash.** The new U-Boot refuses this file in
> `cp.uboot`, the old one doesn't.

Writing it directly from the old U-Boot is also possible, but needs an extra step:
[README of the old version](https://github.com/LeZerb/vocore1-uboot/blob/7a7ecd5f4395a32fb7ff037b62b29d19b8445582/vocore/README.md).

### The board has the NEW U-Boot

The rest of this README is about the new U-Boot.

> **⚠️ Don't patch values in RAM any more.** The changes with `mm.l` from the README of
> the old version (flash size, size for `cp`) are only for the old U-Boot. The new one
> doesn't need them, and has something else at those addresses.

### What has been tested on a board

> **ℹ️ This version runs on a board with the 16 MB flash module.** The following worked:
> writing this U-Boot to the flash, its start from the flash and from RAM, `reset`, the
> console, the detection of the flash chip, `mw`, `md`, `mdio.r`, `rf r`, `loadb` at 57600,
> 230400 and 250000 bps, `autostart no`, and the start of Linux with `bootm 0xBC050000`.
>
> **Not tested on a board:** a transfer at a new speed without pressing Enter first,
> `cp.linux`, a saved `autostart no`, `tftpboot`, and other flash chips. They were only
> checked against the source, and most of it in an emulator. After a change of the source,
> [try the new build from RAM](#starting-u-boot-from-ram) before you flash it.

## What is different from the original

- The 16 MB flash chip W25Q128BV is recognized. It has its own entry in the list, and all
  chips of the original are still there.
- `cp.linux` and `cp.uboot` use the size you type, or the size of the file loaded
  last. The original could use a random value from the RAM instead. They write the file
  from the address it was loaded to, and refuse a size that isn't a number.
- `cp.linux` and `cp.uboot` check that the size fits into the partition. With a size that
  was too big, `cp.uboot` of the original could also damage the settings and the WiFi
  calibration.
- `loadb` stops a transfer that is bigger than the Linux partition, and aborts if no
  transfer starts within 20 seconds. It refuses addresses that can't work.
- `loadb` can run at up to 500000 bps. It tells address and speed apart by itself. After
  switching the terminal, you can send the file at once or press Enter first. The
  console stays at the new speed until a reset or another speed. If the speed doesn't work,
  it goes back.
- The console always starts at 57600. The `baudrate` setting was removed.
- `bootm` writes the data cache back before it starts a program or Linux. The original
  didn't, so a program loaded to the default address could hang at its start.
- After `setenv autostart no`, `bootm` only checks an image, also a Linux image. If the setting
  is saved, the console opens after every start. The original started Linux in both cases.
- Kernels are unpacked from 0x81000000 instead of 0x80300000. In the original, a big
  LZMA kernel overwrote itself and failed with `LZMA ERROR 1`.
- If Linux can't be started (for example `Bad Magic Number`), the console opens. The
  original stopped there.
- The boot delay is 5 seconds, also if the setting is 0 or invalid. Only `x`
  ends it. In the original, 0 or an invalid setting locked the console.
- `mw` works. It did nothing in the original.
- `rf` and `mdio` without parameters print their help.
- `erase all`, `mdio.anon` and `mdio.anoff` were removed.
- The unused default settings of another board (`u_b`, `u_fs` and others) were removed.
- U-Boot can be started from RAM, to test it or to update from it.
- `version` shows who built this U-Boot, from which tag or commit, and when. It also
  shows whether it is the flash or RAM version.

## Building

Use Linux or WSL (Debian/Ubuntu packages: `git make gcc gcc-multilib flex
bison python3 zlib1g-dev`). The directories can be anywhere, but the paths must be
absolute and without spaces.

    sh vocore/build-toolchain.sh /tmp/tcbuild $HOME/vocore-tc
    sh vocore/build-uboot.sh /tmp/ubuild $HOME/vocore-tc ram

The results are in `/tmp/ubuild/uboot/`:

- `uboot-mtd0.bin` is for the flash: 196608 bytes, the size of the U-Boot partition
  (mtd0).
- `uboot-RAM.bin` is the same code, only to be started from RAM. **Never write it to
  the flash.** Without `ram` at the end of the command, only the first file is built.

The build date is part of the binary, so every build has another checksum, even
if the source is the same.

`build-uboot.sh` asks git which version it builds. The command `version` then shows it with
the build date, `LeZerb 1.0.0, YYYYMMDD HH:MM:SS`:

| Source | Example |
|---|---|
| commit with a tag | `LeZerb 1.0.0` |
| commit without a tag | `LeZerb 7a7ecd5` (the short id, as in `git log --oneline`) |
| files changed since the commit | `LeZerb 7a7ecd5-dirty` or `LeZerb 1.0.0-dirty` |
| no git repository, such as an unpacked ZIP file | `LeZerb` |

New files that git doesn't know yet don't count as a change.

**Tags with up to 5 characters, such as `1.0.0`, are best.** The text then fits into the
space of the original build date, and two releases with the same code only differ in this
text and the header. A longer tag, such as `v1.0.0` or `1.0.10`, works too, but the data
behind the text moves. The build prints a warning then.

### Builds on GitHub

GitHub builds U-Boot after every push to a branch. The files are at the bottom of the page
of the run, under [Actions](https://github.com/LeZerb/vocore1-uboot/actions).

A tag with three numbers, with or without `v`, publishes a release:

    git tag 1.0.0
    git push LeZerb 1.0.0

After the build, both files and their checksums are under
[Releases](https://github.com/LeZerb/vocore1-uboot/releases), and `version` shows the
tag exactly as you typed it. Other tags don't publish anything. The tag must be on a commit
that contains `.github/workflows/release.yml`.

> **ℹ️ Nobody has tested these files on a board.** Every build is a new one, so
> [start it from RAM](#starting-u-boot-from-ram) before you flash it.

## Files

- `build-toolchain.sh`: builds the compiler from GNU sources: binutils 2.17 and
  gcc 3.4.2 with one change in `gcse.c` (`hoist_code`, part of gcc since 3.4.5).
  Without this change the binary differs from the original.
- `build-uboot.sh`: builds U-Boot, pads it to 192 KB and prints the checksum.
- `ramversion.py`: makes `uboot-RAM.bin`, used by `build-uboot.sh`.
- `RAMTEST.md`: checklist for a RAM test on the board.
- `config`, `autoconf.h`: the U-Boot configuration.
- `vocore-uboot-dump.bin`: dump of mtd0 from the board with the original U-Boot,
  sha256 `fcd408edbb8190e20194bd9585db902da635d3f5b0856cf310b57feb0d47516d`.
- `SHA256SUMS`: checksums of the `.bin` files in this directory. Check them with
  `cd vocore && sha256sum -c SHA256SUMS`.

# Using this U-Boot

Console: it always starts with 57600 baud, 8N1. There is no setting for it any more, and
a saved `baudrate` variable is ignored. Only `loadb` can
[change the speed](#higher-speed), until the next reset. Press `x` right after
power-on. Numbers in commands are hexadecimal, with or without `0x`. Exceptions are
`bootdelay` (seconds), the speed of `loadb` and the register numbers of `rf` and
`mdio`.

## Starting U-Boot from RAM

U-Boot can start another U-Boot from RAM. This doesn't change the flash, and
after switching the board off and on, the installed U-Boot is back. It works from the
old U-Boot too.

    loadb
    bootm

Send `uboot-RAM.bin` with Kermit. `bootm` shows `Image Name: U-Boot for RAM`, then the
new U-Boot starts. Press `x` again to get its console.

If the speed was changed with `loadb`, `bootm` first asks you to switch the terminal back
to 57600 and to press Enter. See [Higher speed](#higher-speed).

To check which one is running, type `version`. The end of the line tells it:

    Version: LeZerb <tag or commit>, <build date>, RAM version
    Version: LeZerb <tag or commit>, <build date>, flash version

[Building](#building) explains `<tag or commit>`.

The commands in the RAM version are real: `erase`, `cp.linux`, `cp.uboot` and
`saveenv` change the flash. [RAMTEST.md](RAMTEST.md) is a checklist of what to test
without them.

<a id="updating"></a>

## ⚠️ IMPORTANT: updating U-Boot

**A mistake here leaves the board without a boot loader, and it can then only
be repaired by programming the flash chip directly.** Only do this if you
really need to, with a stable power supply.

These steps are only for the new U-Boot, started from the flash or
[from RAM](#starting-u-boot-from-ram). If the board still has the old one, begin
with [The board has the old U-Boot](#the-board-has-the-old-u-boot).

Make a backup of the U-Boot and factory partitions first, from Linux
(`cat /proc/mtd` shows their numbers), and store it on another computer.

1. Load `uboot-mtd0.bin` with Kermit. `Total Size` must be
   `0x00030000 = 196608 Bytes`. With any other size it is the wrong file.

       loadb

2. Check the loaded file. `autostart no` makes `bootm` check it without
   starting it. Don't save this setting.

       setenv autostart no
       bootm

3. **Compare the output of `bootm`. Continue only if it shows both:**

   - `Image Name: SPI Flash Image`
   - `Verifying Checksum ... OK`

   If one of them is missing or different, don't erase anything. Start again with step 1.

4. Erase and write. `cp.uboot` uses the size of the loaded file and must report
   `196608 byte`. If a bigger file was loaded, such as a Linux image, it refuses
   with `Too big`. It also refuses `uboot-RAM.bin`. It can't recognize other wrong
   files, so don't skip steps 1 to 3.

       erase uboot
       cp.uboot

5. Check what is in the flash now.

       bootm 0xBC000000

6. **Compare the output of `bootm` again. Restart only if it shows both:**

   - `Image Name: SPI Flash Image`
   - `Verifying Checksum ... OK`

7. Restart the board, press `x` and type `version`. The line must end with
   `flash version`.

If a line in step 6 is missing or different, or if step 4 goes wrong, **don't restart and
don't switch off**. U-Boot is still running from RAM, and the image is still loaded.
Repeat steps 4 to 6.

If `cp.uboot` refuses the file after `erase uboot`, the flash is empty. **Don't
restart and don't switch off here either.** Load `uboot-mtd0.bin`, check it as in steps 2
and 3, run `cp.uboot` again and continue with step 5.

## Checking an image without starting it

    setenv autostart no
    bootm

`bootm` then checks the file loaded last, `bootm 0xBC050000` the Linux image in the flash and
`bootm 0xBC000000` the U-Boot there. It shows `Verifying Checksum ... OK` or an error, and then
`Only checked, not started`. The speed of the console stays, and a loaded file isn't changed,
so `cp.linux` and `cp.uboot` can write it afterwards. Only the check of the flash uses the RAM
from 0x81000000, which a file of more than 15 MB can reach.

- **For a Linux image, the checksum only covers the kernel**, not the root file system behind
  it. To check that the whole file has arrived, compare `Total Size` of `loadb` with the size
  of the file. Kermit also checks every packet.
- `setenv autostart` (without a value) lets `bootm` start images again. Only the value `no`
  prevents a start.
- Without `saveenv`, the setting is gone after a restart. **If you save it, Linux isn't started
  after power-on any more:** the console opens at once, without the boot delay. To go back,
  type `setenv autostart` and `saveenv`.
- The old U-Boot only stops for U-Boot images. It starts Linux anyway.

## Writing a Linux image

`erase linux` erases everything from 0x50000 to the end, including the saved
settings of the installed firmware. On a 16 MB flash module it must report
`length 0xFB0000`.

    loadb
    erase linux
    cp.linux
    bootm 0xBC050000

- `cp.linux` without a size uses the size of the file loaded last. `cp.linux SIZE`
  uses SIZE, a hexadecimal number with or without `0x`. If it contains anything else,
  such as a typo, nothing is written.
- If the size is bigger than the partition, `cp.linux` and `cp.uboot` print
  `Too big` with the size and the limit, and write nothing. The limit of `cp.uboot`
  is 0x30000. The limit of `cp.linux` is the size of the detected chip minus
  0x50000.
- Without any size they print `No size` and write nothing.

## `loadb [address] [speed]`

- **address**: hexadecimal, from 80001000 to 81DD0000. Without it, the file goes to
  80100000, which is right for `cp.linux`, `cp.uboot` and `bootm`.
- **speed**: one of the speeds listed below. Without it, the speed doesn't change.

U-Boot recognizes by the value which one is the address and which one is the speed. So
each of them can be left out, and the order doesn't matter:

    loadb 230400
    loadb 81000000
    loadb 81000000 230400

`loadb` waits 20 seconds for the start of the transfer, at every speed. Then it aborts, and
you can type it again. A transfer that has started has no time limit. Ctrl+C aborts
`loadb` at any time while it waits. After an aborted transfer, `cp.linux` and `cp.uboot`
write nothing until you load a file or type a size.

Anything that is neither a possible address nor a possible speed is refused at once,
before anything is switched or loaded. So are two addresses or two speeds.

The last 2 MiB of the RAM, from 0x81E00000, are kept free for U-Boot, which uses about
760 KB of them. The highest address leaves room for a whole U-Boot image (192 KB) before
that.

### Size limit

The biggest file that `loadb` takes is the size of the Linux partition, because
nothing bigger can be written. It depends on the flash chip:

| Flash | Limit |
|---|---|
| 4 MB | 3866624 bytes (0x3B0000) |
| 8 MB | 8060928 bytes (0x7B0000) |
| 16 MB | 16449536 bytes (0xFB0000) |

`loadb` prints the limit when it starts. If the file is bigger, U-Boot tells the
sender to stop and prints `FILE TOO BIG, TRANSFER ABORTED!`. The stored size is then
0, so `cp.linux` and `cp.uboot` write nothing until you load another file.

- Senders that transmit the file size first, such as newer Tera Term versions,
  are stopped before the data. All others are stopped when the limit is reached.
- The file must also fit between the address and 0x81E00000. From 80100000 this is
  always the case, a higher address can have a lower limit.
- If Tera Term stays at 0 bytes, the packet with the file size was damaged. Cancel
  in Tera Term, press Ctrl+C and start again.

### Higher speed

    loadb 230400

| Speed | Deviation of the board | |
|---|---|---|
| 57600 | +0.9 % | used after every start |
| 115200 | -1.4 % | |
| 125000 | exact | not a standard speed |
| 230400 | -1.4 % | try this one first |
| 250000 | exact | not a standard speed |
| 500000 | exact | not a standard speed |

460800 and 921600 are missing because the board would be off by more than 8 %.

In Tera Term:

1. Type the command. U-Boot asks for the new speed.
2. Setup > Serial port: type the same number into Speed and confirm.
3. Send the file within 20 seconds: File > Transfer > Kermit > Send.

To see first whether the text is readable at the new speed, press Enter before step 3.
U-Boot then prints `Ready for binary (kermit) download`, and you have another 20 seconds to
send the file. Without Enter, this text doesn't appear.

After the transfer the console stays at this speed, also for the next `loadb`.
`loadb 57600` or another speed changes it again, also only together with a transfer.

**U-Boot only keeps a new speed that works in both directions.** The proof is the second
Kermit packet, because the terminal only sends it after it has read the answer to the first
one. The console goes back to the speed from before if:

- neither Enter nor the start of a transfer arrives within 20 seconds,
- the second packet doesn't arrive within another 20 seconds,
- you press Ctrl+C before that.

U-Boot first says so at the new speed. You then have 5 seconds to switch the terminal, before
it changes the speed and says so again at the old one. Once the transfer is
running, the speed is proven and stays, even if you abort the transfer.

**After every start the console is back at 57600:**

- `reset` and `bootm` ask you to switch the terminal to 57600 and to press Enter. After 20
  seconds they go on without it. If `bootm` [only checks an
  image](#checking-an-image-without-starting-it), the speed stays.
- If you switch the board off and on, set the terminal to 57600 yourself.
- `go` changes nothing. It only reminds you that the started program may use another baud
  rate, because U-Boot can't know it.

If it doesn't work:

- No readable text after Enter, or the transfer doesn't start: the USB adapter or its
  driver doesn't support this speed. Cancel the transfer in the terminal, set the speed from
  before again and wait. U-Boot returns to it after 45 seconds at the latest and says so. Then
  try another speed.
- Still no text at the speed from before: disconnect the terminal program from the port and
  connect it again.
- The transfer starts, but keeps stopping: cancel it, press Ctrl+C, and try a lower speed. The
  console is still at the new speed then.
- Nothing helps: switch the board off and on. It always starts with 57600, and
  `loadb` doesn't change the flash.

About Prolific adapters (PL2303): the chip can produce all of these speeds, but the
data sheet of the PL2303HXD lists only 57600, 115200 and 230400 of them as supported
by the driver. In a test with a Prolific adapter, 250000 worked,
although the adapter ran at 240000, and 500000 didn't.

Tera Term can also send bigger packets, which helps most at high speeds: set
`KmtLongPacket=on` in `TERATERM.INI` and restart Tera Term.

## Boot delay

The time for pressing `x` is 5 seconds. Then Linux starts. Only `x` ends the delay
early, other keys and noise on the serial line are ignored. Values below 1 and
anything that isn't a number count as 5 seconds.

A valid saved value still wins. The old U-Boot used 1 second, and its `saveenv` also
saved this value. If the time stays at 1 second, `printenv bootdelay` shows it. To
change it:

    setenv bootdelay 5
    saveenv

## Size of the kernel

U-Boot copies the image to 0x81000000 and unpacks it to 0x80000000. This gives these
limits:

- An unpacked kernel can have up to 16 MB. The old U-Boot failed with `LZMA ERROR 1`
  if the kernel was much bigger than 3 MB, for example with the Linux 5.10 kernels of
  OpenWrt 22.03.
- The image itself (kernel, or kernel with its own loader) can have about 15.2 MB. A
  bigger one is refused with `Image too big`, and the console opens. The root file system
  doesn't count, because U-Boot doesn't load it.

Images with their own loader (lzma-loader) still work. The same limits apply to images
that are started from RAM with `loadb` and `bootm`.

## Old environment variables that should be removed

This version only has these built-in settings: `bootdelay`, `ethaddr`, `ipaddr` and
`serverip`. They are used as long as no settings have been saved.

If `saveenv` was used in the old U-Boot, its settings are still in the flash and are used
by this version too. They include leftovers from another board, which do nothing useful
here because they need commands that don't exist (`run`, `protect`, `cp.b`) or addresses
outside the RAM. `u_b` and `u_fs` are meant to erase and rewrite the boot loader and file
system of that other board, so it is safer to get rid of them.

`printenv` shows whether the variables are there. If so:

    setenv u_b
    setenv u_fs
    setenv u-boot
    setenv load
    setenv loadfs
    setenv test_tftp
    setenv flash_self
    setenv kernel_addr
    setenv ramargs
    setenv addip
    setenv addmisc
    setenv bootcmd
    setenv baudrate
    saveenv

`setenv NAME` without a value deletes a variable. `bootcmd` and `baudrate`
have no effect: Linux is always started from 0xBC050000, and the console always starts
at 57600.

## Other quirks

- There is no `run` command. A saved command is started with `$(NAME)`, and only
  one command per variable works.
- `cp` only writes images to the flash (`cp.linux`, `cp.uboot`). It doesn't copy
  memory.
- An unknown flash chip is treated like the entry with the most similar ID of the
  same manufacturer. If there is none, the first entry (4 MB) is used.

## Flash layout

| Start | Size | Content |
|---|---|---|
| 0x00000 | 192 KB | U-Boot (`erase uboot`, `cp.uboot`) |
| 0x30000 | 64 KB | U-Boot settings (`saveenv`) |
| 0x40000 | 64 KB | factory data, WiFi calibration |
| 0x50000 | rest | Linux and its settings (`erase linux`, `cp.linux`) |
