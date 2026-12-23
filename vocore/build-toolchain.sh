#!/bin/sh
# Builds the compiler that reproduces the VoCore U-Boot of May 30 2014:
# binutils 2.17 + gcc 3.4.2 with one hoist_code fix (upstream since 3.4.5).
# Needs: git, make, gcc with 32-bit support (gcc-multilib), flex, bison.
# Usage: sh vocore/build-toolchain.sh WORKDIR PREFIX   (both absolute)
set -e
W=$1; P=$2; J=${J:-4}; mkdir -p "$W" "$P"; cd "$W"
[ -d binutils ] || git -c advice.detachedHead=false clone -q --depth 1 -b binutils-2_17 https://github.com/gnutools/binutils-gdb binutils
[ -d gcc ] || git -c advice.detachedHead=false clone -q --depth 1 -b releases/gcc-3.4.2 https://github.com/gcc-mirror/gcc gcc
G=gcc/gcc
# 1) the one change that matters for the generated code
sed -i '/These tests should be the same as the tests above/{n;s/hoist_vbeout/hoist_exprs/}' $G/gcse.c
grep -A1 'should be the same as the tests above' $G/gcse.c | grep -q hoist_exprs
# 2) only so that a modern bison accepts the grammar
sed -i -E '/^\t\t\{ \$\$ = start_(struct|enum)/s/\$\$ =/$<ttype>$ =/; s/yychar = YYLEX;/yychar = yylex ();/' $G/c-parse.in
export CC="gcc -m32" CFLAGS="-O1 -w -std=gnu89 -fcommon -fgnu89-inline -fno-strict-aliasing -D_FORTIFY_SOURCE=0"
H="--build=i686-pc-linux-gnu --host=i686-pc-linux-gnu --target=mipsel-linux --prefix=$P --disable-nls"
mkdir -p b-binutils b-gcc
(cd b-binutils && ../binutils/configure $H --disable-werror && make -j$J MAKEINFO=true all-gas all-ld all-binutils && make MAKEINFO=true install-gas install-ld install-binutils) >binutils.log 2>&1
PATH=$P/bin:$PATH; export PATH
(cd b-gcc && ../gcc/configure $H --enable-languages=c --without-headers --with-newlib --with-gnu-ld --with-gnu-as --disable-shared --disable-threads && make -j$J MAKEINFO=true all-gcc && make MAKEINFO=true install-gcc) >gcc.log 2>&1
"$P/bin/mipsel-linux-gcc" --version | head -1
