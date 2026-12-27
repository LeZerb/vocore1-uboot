# U-Boot for the VoCore 1 (RT5350)

> ## ⚠️ WARNING: read [vocore/README.md](vocore/README.md) before you write anything to the flash
>
> **A mistake while updating U-Boot leaves the board without a boot loader. It
> then no longer starts and can only be repaired by programming the flash chip
> directly.**
>
> Follow the steps in the section "IMPORTANT: updating U-Boot" exactly, and make a
> backup first. If the board still runs the old U-Boot, begin with
> [The board has the old U-Boot](vocore/README.md#the-board-has-the-old-u-boot).

This is the source of the U-Boot 1.1.3 boot loader of the VoCore 1, based on
the Ralink U-Boot 4.0.0.0.

**[vocore/README.md](vocore/README.md)** describes everything specific to the
VoCore: how to build it, how to update it safely, how to write large Linux
images, and the quirks of this U-Boot.

The file [README](README) is the general documentation of the U-Boot project.
It doesn't cover the VoCore.
