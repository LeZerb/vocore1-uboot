#!/bin/sh
# Builds this U-Boot and prints the checksum of the result.
# Usage: sh vocore/build-uboot.sh WORKDIR TOOLCHAIN_PREFIX [ram]
# WORKDIR and TOOLCHAIN_PREFIX must be absolute. TOOLCHAIN_PREFIX is the PREFIX
# that was given to build-toolchain.sh.
# The result is uboot-mtd0.bin, for the flash. With "ram" there is also
# uboot-RAM.bin: the same code, but only to be started from RAM with loadb and
# bootm. Never write that file to the flash.
# The command version shows the tag of the commit, or the short id of the commit if
# it has no tag. "-dirty" behind it means that files were changed since the commit.
# Without git, only the build date is shown.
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
# safe.directory: also works if the repository belongs to another user, as in WSL
g() { GIT_OPTIONAL_LOCKS=0 git -c safe.directory='*' -C "$SRC" "$@"; }
VERSION=; TAG=
if [ -e "$SRC/.git" ] && COMMIT=$(g rev-parse --short HEAD); then
	TAG=$(g describe --tags --exact-match HEAD 2>/dev/null) || TAG=
	# tags with characters that don't fit into the source are not used
	case $TAG in *[!A-Za-z0-9._/+-]*) TAG=;; esac
	VERSION=${TAG:-$COMMIT}
	CHANGES=$(g status --porcelain --untracked-files=no)
	if [ -n "$CHANGES" ]; then VERSION=$VERSION-dirty; TAG=; fi
fi
TEXT="LeZerb${VERSION:+ $VERSION}, $(date '+%Y%m%d %H:%M:%S')"
mkdir -p "$W/uboot"
(cd "$SRC" && tar cf - --exclude=./.git --exclude=./vocore .) | (cd "$W/uboot" && tar xf -)
cd "$W/uboot"
sh ./mkconfig rt2880 mips ralink_soc rt2880 2>/dev/null
cp "$HERE/config" .config; cp "$HERE/autoconf.h" autoconf.h
sed -i "s|^#define BUILD_TEXT .*|#define BUILD_TEXT \"$TEXT\"|" lib_mips/board.c
PATH=$T:$PATH make -j1 CONFIG_CROSS_COMPILER_PATH="$T" >build.log 2>&1 || { tail -20 build.log; exit 1; }
# pad to the size of the 192 KB uboot partition, like a dump of /dev/mtd0
python3 -c "d=open('uboot.img','rb').read(); assert len(d)<=196608; open('uboot-mtd0.bin','wb').write(d.ljust(196608,b'\xff'))"
if ! grep -qaF "$TEXT" uboot-mtd0.bin; then
	echo "The version is missing in the result"; exit 1
fi
if [ -n "$RAM" ]; then
	python3 "$HERE/ramversion.py" uboot.img uboot-RAM.bin
fi
echo "Version: $TEXT"
# The original build date had room for 31 characters. A longer text works, but it moves
# the data behind it, so that much more than the text differs from the previous release.
if [ -n "$TAG" ] && [ ${#TEXT} -gt 31 ]; then
	echo "${GITHUB_ACTIONS:+::warning::}The tag $TAG has more than 5 characters. U-Boot works, but its data moves."
fi
ls -l "$W"/uboot/uboot-*.bin
sha256sum "$W"/uboot/uboot-*.bin
