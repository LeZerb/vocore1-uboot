# VoCore 1 U-Boot (RT5350, May 30 2014)

The source in this repository builds the U-Boot of the VoCore 1. The
result is the original U-Boot with one change: in the list of flash chips
(`drivers/spi_flash.c`), the entry of the S25FL129P was replaced by the 16 MB chip
W25Q128BV (ID `ef 40 18`).

The entry was replaced instead of adding a new one to keep the change as small as
possible. The S25FL129P isn't used on this board, and both chips have the same size
and layout (256 sectors of 64 KB). The list keeps its length, so everything else in
the binary stays where it was. Only 19 of 196608 bytes differ from the dump of the
board: 7 for the name, 4 for the chip ID and 8 for the checksums.

## Building

Use Linux or WSL (Debian/Ubuntu packages: `git make gcc gcc-multilib flex
bison python3 zlib1g-dev`). The directories can be anywhere, but the paths must be
absolute and without spaces.

    sh vocore/build-toolchain.sh /tmp/tcbuild $HOME/vocore-tc
    sh vocore/build-uboot.sh /tmp/ubuild $HOME/vocore-tc

The result is `/tmp/ubuild/uboot/uboot-mtd0.bin`, 196608 bytes, the size of
the U-Boot partition (mtd0).

## Files

- `build-toolchain.sh`: builds the compiler from GNU sources: binutils 2.17 and
  gcc 3.4.2 with one change in `gcse.c` (`hoist_code`, part of gcc since 3.4.5).
  Without this change the binary differs from the original.
- `build-uboot.sh`: builds U-Boot, pads it to 192 KB and compares its checksum with
  the expected one, sha256
  `27b3dc6f8c919ca9f0c31815bfa96b4dabe6797b1e535faa1852785428361c55`.
- `config`, `autoconf.h`: the U-Boot configuration.
- `SHA256SUMS`: checksums of the `.bin` files in this directory. Check them with
  `cd vocore && sha256sum -c SHA256SUMS`.
- `vocore-uboot-dump.bin`: dump of mtd0 from the board with the original U-Boot,
  sha256 `fcd408edbb8190e20194bd9585db902da635d3f5b0856cf310b57feb0d47516d`.

U-Boot stores its build date in the binary. The script therefore uses the
original date. `STAMP= sh vocore/build-uboot.sh ...` uses the current date.

# Quirks of this U-Boot

They apply to the original U-Boot and also to builds with the W25Q128BV flash
entry, unless noted otherwise. The RAM addresses are only valid for these
builds. Everything here was checked against the source and in an emulator.

Console: 57600 baud, 8N1. Press `x` right after power-on. Numbers in commands are
hexadecimal, with or without `0x`. The exception is `bootdelay`, in seconds.

`mm.l ADDRESS` is the way to change a value in RAM: type the new value and
Enter, then `.` and Enter to leave. The changes are lost at every restart.

| RAM address | Content |
|---|---|
| `0x81ffe14c` | size used by `cp.linux` and `cp.uboot`, random after power-on |
| `0x81ffe174` | address of the flash entry in use |
| `0x81fccc30` | number of 64 KB sectors in the 4 MB entry (W25Q32BV), normally `40` |

## ⚠️ IMPORTANT: updating U-Boot

**A mistake here leaves the board without a boot loader, and it can then only
be repaired by programming the flash chip directly.** Only do this if you
really need to, with a stable power supply.

The trap: `cp.uboot` ignores the size you type if the value at `0x81ffe14c` is
above 0. U-Boot never clears this value, so after power-on it is random. If it
is too big, nothing is written. After `erase uboot` the flash is then empty.
**Set the value to 0, or to the correct size, before you erase.**

Make a backup of the U-Boot and factory partitions first, from Linux
(`cat /proc/mtd` shows their numbers), and store it on another computer.

1. Load the 196608 byte image (`uboot-mtd0.bin`). `loadb` takes no address.
   Send the file with Kermit.

       loadb

2. Check the loaded file. `autostart no` makes `bootm` check it without
   starting it. Don't save this setting. Continue only after
   `Verifying Checksum ... OK`.

       setenv autostart no
       bootm

3. Set the size to 0 and check it. The last command must show `00000000`.

       mm.l 0x81ffe14c
       0
       .
       md.l 0x81ffe14c 1

4. Erase and write. The second command must report `196608 byte`.

       erase uboot
       cp.uboot 30000

5. Check the flash. Restart only after `Verifying Checksum ... OK`.

       bootm 0xBC000000

If step 4 or 5 goes wrong, **don't restart and don't switch off**. U-Boot is
still running from RAM, and the image is still loaded. Repeat steps 3 to 5.

## `cp.linux` and `cp.uboot` only use the typed size if the value in RAM is 0

- `cp.linux SIZE` uses SIZE only if the value at `0x81ffe14c` is 0 (or negative
  as a signed number). Otherwise it uses the value in RAM. The number printed
  in `Copy linux image[... byte]` (decimal) is the size that is really used.
- `loadb` doesn't set this value, `tftpboot` does.
- A write that doesn't fit into the flash is refused without an error message.
  The only sign is that no dots appear after the `raspi_write` line.
- If the value is 0, always type a size. Without one, the command reads from
  address 0, which can crash U-Boot.

## Writing big Linux images to a 16 MB flash module

The original U-Boot doesn't know the 16 MB chip W25Q128BV. It prints
`Warning: un-recognized chip ID` at start and treats the chip as a 4 MB
W25Q32BV. `erase linux` then only erases up to 4 MB, and bigger images are not
written. With the W25Q128BV entry in the flash table the chip is recognized,
and steps 1 and 2 are not needed.

**⚠️ Do this only if the module really has 16 MB, never on an 8 MB module.** The
8 MB W25Q64BV is already recognized with its full size. If the size is set to
16 MB for a smaller chip, `erase linux` runs past its end and starts again at
address 0. **That erases U-Boot, the settings and the WiFi calibration.**

1. Check the entry in use. This must show `81fccc20`, otherwise stop here.
   (`81fccc38` is the 8 MB W25Q64BV.)

       md.l 0x81ffe174 1

2. Set the number of sectors from `40` (4 MB) to `100` (16 MB). This is needed
   again after every restart.

       mm.l 0x81fccc30
       100
       .

3. Load the image. Then set the size to 0, see above.

       loadb
       mm.l 0x81ffe14c
       0
       .

4. Erase and write. `erase linux` must report `length 0xFB0000`. SIZE is the
   size of the image in bytes, in hexadecimal.

       erase linux
       cp.linux SIZE

5. Start it from the flash.

       bootm 0xBC050000

`erase linux` erases everything from 0x50000 to the end, including the saved
settings of the installed firmware.

## Boot delay

The time for pressing `x` is 1 second. To get 5 seconds:

    setenv bootdelay 5
    saveenv

**Never set it to 0** or to something that isn't a number. U-Boot then no longer
looks at the keyboard, and the console can't be reached any more. Any key other
than `x` starts Linux immediately.

## Default environment variables that should be removed

As long as no settings have been saved, U-Boot uses its built-in ones. Several
are leftovers from another board. In this U-Boot they do nothing useful,
because they need commands that don't exist here (`run`, `protect`, `cp.b`) or
addresses outside the RAM. `u_b` and `u_fs` are meant to erase and rewrite the
boot loader and file system of that other board, so it is safer to get rid of
them:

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
    saveenv

`setenv NAME` without a value deletes a variable. `bootcmd` is not used at
start: Linux is always started from 0xBC050000.

## Other quirks

- **Never use `erase all`.** It also erases U-Boot, the settings and the factory
  partition. The factory partition holds the WiFi calibration of this board and
  can't be restored without a backup.
- There is no `run` command. A saved command is started with `$(NAME)`, and only
  one command per variable works.
- `mw` is listed in the help, but does nothing. `cp` only knows `cp.linux` and
  `cp.uboot`; `cp.l` and `cp.b` only print the help text.
- An unknown flash chip is treated like the entry with the most similar ID of the
  same manufacturer. If there is none, the first entry (4 MB) is used.
- Without a valid Linux image in the flash, U-Boot stops after
  `Bad Magic Number` instead of opening the console. Restart and press `x`.
- `LZMA ERROR 1` at start: the compressed kernel is copied to 0x80300000 and
  unpacked to 0x80000000. If the unpacked kernel is much bigger than 3 MB, it can
  overwrite the part that has not been read yet. Such a kernel needs its own
  loader (lzma-loader).

## Flash layout

| Start | Size | Content |
|---|---|---|
| 0x00000 | 192 KB | U-Boot (`erase uboot`, `cp.uboot`) |
| 0x30000 | 64 KB | U-Boot settings (`saveenv`) |
| 0x40000 | 64 KB | factory data, WiFi calibration |
| 0x50000 | rest | Linux and its settings (`erase linux`, `cp.linux`) |
