#!/bin/sh
# Builds this U-Boot and prints the checksum of the result.
# Usage: sh vocore/build-uboot.sh WORKDIR TOOLCHAIN_PREFIX [ram]
# WORKDIR and TOOLCHAIN_PREFIX must be absolute. TOOLCHAIN_PREFIX is the PREFIX
# that was given to build-toolchain.sh.
# The result is uboot-mtd0.bin, for the flash. With "ram" there is also
# uboot-RAM.bin: the same code, but only to be started from RAM with loadb and
# bootm. Never write that file to the flash.
# The source is copied to a new directory WORKDIR/uboot, so the repository
# stays clean. The build date is part of the binary, so every build has another
# checksum.
set -e
HERE=$(cd "$(dirname "$0")" && pwd); SRC=$(dirname "$HERE")
W=$1; T=$2/bin; RAM=$3
if [ -n "$RAM" ] && [ "$RAM" != ram ]; then W=; fi
if [ -z "$W" ] || [ ! -x "$T/mipsel-linux-gcc" ]; then
	echo "Usage: sh vocore/build-uboot.sh WORKDIR TOOLCHAIN_PREFIX [ram] (absolute paths)"; exit 1
fi
if [ -e "$W/uboot" ]; then echo "$W/uboot already exists, use another WORKDIR"; exit 1; fi
mkdir -p "$W/uboot"
(cd "$SRC" && tar cf - --exclude=./.git --exclude=./vocore .) | (cd "$W/uboot" && tar xf -)
cd "$W/uboot"
sh ./mkconfig rt2880 mips ralink_soc rt2880 2>/dev/null
cp "$HERE/config" .config; cp "$HERE/autoconf.h" autoconf.h
PATH=$T:$PATH make -j1 CONFIG_CROSS_COMPILER_PATH="$T" >build.log 2>&1 || { tail -20 build.log; exit 1; }
# pad to the size of the 192 KB uboot partition, like a dump of /dev/mtd0
python3 -c "d=open('uboot.img','rb').read(); assert len(d)<=196608; open('uboot-mtd0.bin','wb').write(d.ljust(196608,b'\xff'))"
if [ -n "$RAM" ]; then
	python3 "$HERE/ramversion.py" uboot.img uboot-RAM.bin
fi
ls -l "$W"/uboot/uboot-*.bin
sha256sum "$W"/uboot/uboot-*.bin
