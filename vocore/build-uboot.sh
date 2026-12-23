#!/bin/sh
# Builds this U-Boot and compares the result with the file EXPECTED.
# Usage: sh vocore/build-uboot.sh WORKDIR TOOLCHAIN_PREFIX   (both absolute)
# TOOLCHAIN_PREFIX is the PREFIX that was given to build-toolchain.sh.
# The source is copied to a new directory WORKDIR/uboot, so the repository
# stays clean. The original build date is used, because it is part of the
# binary. STAMP= (empty) uses the current date instead; the result then
# can't match.
set -e
EXPECTED=vocore-uboot-dump.bin
HERE=$(cd "$(dirname "$0")" && pwd); SRC=$(dirname "$HERE")
W=$1; T=$2/bin; STAMP=${STAMP-1}
if [ -z "$W" ] || [ ! -x "$T/mipsel-linux-gcc" ]; then
	echo "Usage: sh vocore/build-uboot.sh WORKDIR TOOLCHAIN_PREFIX (both absolute)"; exit 1
fi
if [ -e "$W/uboot" ]; then echo "$W/uboot already exists, use another WORKDIR"; exit 1; fi
if [ -n "$STAMP" ]; then export BUILD_STAMP=1; else unset BUILD_STAMP; fi
mkdir -p "$W/uboot"
(cd "$SRC" && tar cf - --exclude=./.git --exclude=./vocore .) | (cd "$W/uboot" && tar xf -)
cd "$W/uboot"
sh ./mkconfig rt2880 mips ralink_soc rt2880 2>/dev/null
cp "$HERE/config" .config; cp "$HERE/autoconf.h" autoconf.h
PATH=$T:$PATH make -j1 CONFIG_CROSS_COMPILER_PATH="$T" >build.log 2>&1 || { tail -20 build.log; exit 1; }
# pad to the size of the 192 KB uboot partition, like a dump of /dev/mtd0
python3 -c "d=open('uboot.img','rb').read(); assert len(d)<=196608; open('uboot-mtd0.bin','wb').write(d.ljust(196608,b'\xff'))"
ls -l "$W/uboot/uboot-mtd0.bin"
if [ -n "$STAMP" ]; then
	(cd "$HERE" && sha256sum -c SHA256SUMS)
	cmp uboot-mtd0.bin "$HERE/$EXPECTED"
	echo "uboot-mtd0.bin is identical to vocore/$EXPECTED"
fi
