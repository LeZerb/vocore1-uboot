# VoCore 1 U-Boot (RT5350)

The source in this repository builds a U-Boot for the VoCore 1. It is based on the
original one, with support for the 16 MB flash chip W25Q128BV and bug fixes.

## Which U-Boot is on the board?

Press `x` right after power-on and type:

    version

| Output of `version` | The board has | Continue with |
|---|---|---|
| only `U-Boot for VoCore`, no `Version:` line | the **old** U-Boot | [The board has the old U-Boot](#the-board-has-the-old-u-boot) |
| a `Version:` line with `LeZerb` and the day of the build | the **new** U-Boot, built from this source | [The board has the new U-Boot](#the-board-has-the-new-u-boot) |

### The board has the OLD U-Boot

Updating from the old U-Boot needs an extra step before the flash is erased, because its
`cp.uboot` can ignore the size you type and write nothing. Follow the
[README of the old version](https://github.com/LeZerb/vocore1-uboot/blob/7a7ecd5f4395a32fb7ff037b62b29d19b8445582/vocore/README.md).

### The board has the NEW U-Boot

The rest of this README is about the new U-Boot.

> **⚠️ Don't patch values in RAM any more.** The changes with `mm.l` from the README of
> the old version (flash size, size for `cp`) are only for the old U-Boot. The new one
> doesn't need them, and has something else at those addresses.

### Not tested on a board

> **ℹ️ This version has not been tested on a board.** It was only checked against
> the source and in an emulator. The emulator can't confirm the start on the real board,
> `reset`, `tftpboot`, `rf` and `mdio`. If it doesn't start on the board, there is no boot
> loader left.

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
- `bootm` writes the data cache back before it starts a program or Linux. The original
  didn't, so a program loaded to the default address could hang at its start.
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
- `version` shows who built this U-Boot and when.

## Building

Use Linux or WSL (Debian/Ubuntu packages: `git make gcc gcc-multilib flex
bison python3 zlib1g-dev`). The directories can be anywhere, but the paths must be
absolute and without spaces.

    sh vocore/build-toolchain.sh /tmp/tcbuild $HOME/vocore-tc
    sh vocore/build-uboot.sh /tmp/ubuild $HOME/vocore-tc

The result is `/tmp/ubuild/uboot/uboot-mtd0.bin`, 196608 bytes, the size of the
U-Boot partition (mtd0).

The build date is part of the binary, so every build has another checksum, even
if the source is the same.

## Files

- `build-toolchain.sh`: builds the compiler from GNU sources: binutils 2.17 and
  gcc 3.4.2 with one change in `gcse.c` (`hoist_code`, part of gcc since 3.4.5).
  Without this change the binary differs from the original.
- `build-uboot.sh`: builds U-Boot, pads it to 192 KB and prints the checksum.
- `config`, `autoconf.h`: the U-Boot configuration.
- `vocore-uboot-dump.bin`: dump of mtd0 from the board with the original U-Boot,
  sha256 `fcd408edbb8190e20194bd9585db902da635d3f5b0856cf310b57feb0d47516d`.
- `SHA256SUMS`: checksums of the `.bin` files in this directory. Check them with
  `cd vocore && sha256sum -c SHA256SUMS`.

# Using this U-Boot

Console: 57600 baud, 8N1. Press `x` right after power-on. Numbers in commands are
hexadecimal, with or without `0x`. Exceptions are `bootdelay` (seconds) and the register
numbers of `rf` and `mdio`.

<a id="updating"></a>

## ⚠️ IMPORTANT: updating U-Boot

**A mistake here leaves the board without a boot loader, and it can then only
be repaired by programming the flash chip directly.** Only do this if you
really need to, with a stable power supply.

These steps are only for the new U-Boot. If the board still has the old one, begin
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
   with `Too big`. It can't recognize other wrong files, so don't skip steps 1 to 3.

       erase uboot
       cp.uboot

5. Check what is in the flash now.

       bootm 0xBC000000

6. **Compare the output of `bootm` again. Restart only if it shows both:**

   - `Image Name: SPI Flash Image`
   - `Verifying Checksum ... OK`

7. Restart the board, press `x` and type `version`. The line must show the day of the
   new build.

If a line in step 6 is missing or different, or if step 4 goes wrong, **don't restart and
don't switch off**. U-Boot is still running from RAM, and the image is still loaded.
Repeat steps 4 to 6.

If `cp.uboot` refuses the file after `erase uboot`, the flash is empty. **Don't
restart and don't switch off here either.** Load `uboot-mtd0.bin`, check it as in steps 2
and 3, run `cp.uboot` again and continue with step 5.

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

## `loadb [address]`

`loadb` receives a file with Kermit. The address is hexadecimal, from 80001000 to 81DD0000.
Without it, the file goes to 80100000, which is right for `cp.linux`, `cp.uboot` and `bootm`.

`loadb` waits 20 seconds for the start of the transfer. Then it aborts, and
you can type it again. A transfer that has started has no time limit. Ctrl+C aborts
`loadb` at any time while it waits. After an aborted transfer, `cp.linux` and `cp.uboot`
write nothing until you load a file or type a size.

Anything that isn't a possible address is refused at once, before anything is loaded.
`setenv baudrate` doesn't change the speed, the console stays at 57600.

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

This version only has these built-in settings: `bootdelay`, `baudrate`, `ethaddr`,
`ipaddr` and `serverip`. They are used as long as no settings have been saved.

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
    saveenv

`setenv NAME` without a value deletes a variable. `bootcmd` is not used at
start: Linux is always started from 0xBC050000.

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
