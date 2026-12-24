// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the TESTS_LICENSE file.

import expect show *
import io
import png-tools.png-reader show *
import png-tools.png-writer show *

WIDTH ::= 4
HEIGHT ::= 12

/// The lines are split into uncompressed blocks of this size.
LINES-PER-BLOCK ::= 5

main:
  png := PngRandomAccess create-png
  HEIGHT.repeat: | from/int |
    for to := from + 1; to <= HEIGHT; to++:
      next := from
      png.get-indexed-image-data from to --accept-8-bit --no-need-gray-palette: | y-from/int y-to/int bits/int pixels/ByteArray stride/int _ _ |
        expect-equals 8 bits
        expect-equals next y-from
        next = y-to
        (y-to - y-from).repeat: | line/int |
          WIDTH.repeat: | x/int |
            expect-equals (value x (y-from + line)) pixels[line * stride + x]
      expect-equals to next

value x/int y/int -> int:
  return y * 10 + x

create-png -> ByteArray:
  buffer := io.Buffer
  writer := PngWriter buffer WIDTH HEIGHT
      --bit-depth=8
      --color-type=COLOR-TYPE-GRAYSCALE
      --no-compression
  List.chunk-up 0 HEIGHT LINES-PER-BLOCK: | from/int to/int |
    block := io.Buffer
    for y := from; y < to; y++:
      block.write-byte 0  // No filter.
      WIDTH.repeat: | x/int | block.write-byte (value x y)
    writer.write-uncompressed block.bytes
  writer.close
  return buffer.bytes
