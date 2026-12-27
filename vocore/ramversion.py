#!/usr/bin/env python3
"""Makes uboot-RAM.bin from uboot.img, used by build-uboot.sh.

Usage: ramversion.py uboot.img OUTPUT

The code stays the same. Only the text behind the version ("flash version" becomes
"RAM version") and the header change (name, size, load address, checksums), and 64 KB are
added before and after the code.

A U-Boot that starts drops the data cache without writing it back to the RAM. The old U-Boot
doesn't write it back before the start either, so the part that bootm copied last would be
lost. bootm copies backwards or forwards, depending on the address the file was loaded to.
With the extra bytes on both sides, that part is never code.
"""
import struct
import sys
import zlib

img = open(sys.argv[1], 'rb').read()
header = bytearray(img[:64])
size = struct.unpack('>I', header[12:16])[0]
code = img[64:64 + size]
old = b'flash version\0'                               # build_kind in board.c
new = b'RAM version'.ljust(len(old), b'\0')
assert code.count(old) == 1
pad = b'\xff' * 0x10000
data = pad + code.replace(old, new) + pad

# Shown as "Image Name", cp.uboot refuses files with this name. Only 16 bytes: the
# rest of the name field holds the RAM settings for the start from the flash.
header[32:48] = b'U-Boot for RAM'.ljust(16, b'\0')
header[12:16] = struct.pack('>I', len(data))
load = struct.unpack('>I', header[16:20])[0]
header[16:20] = struct.pack('>I', load - len(pad))      # the entry point stays the same
header[24:28] = struct.pack('>I', zlib.crc32(data))
header[4:8] = bytes(4)                                 # checksum of the header
header[4:8] = struct.pack('>I', zlib.crc32(header))
open(sys.argv[2], 'wb').write(header + data)
