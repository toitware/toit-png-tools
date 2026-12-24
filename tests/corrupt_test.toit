// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by an MIT-style license that can be
// found in the TESTS_LICENSE file.

import crypto.crc show *
import expect show *
import host.directory show *
import host.file
import io
import io show BIG-ENDIAN
import png-tools.png-reader show *
import png-tools.png-writer show *

WIDTH ::= 4
HEIGHT ::= 8

main:
  test-error-pngs
  test-truncated
  test-wrong-height
  test-bad-filter
  test-failing-output
  // If a corrupt PNG or a failed write left a blocked task behind, then this
  // program doesn't end, and the test times out.

/// The PngSuite contains some PNGs that are corrupt on purpose.
test-error-pngs:
  directory := "tests/third_party/pngsuite/png"
  counter := 0
  stream := DirectoryStream directory
  while filename := stream.next:
    if not (filename.starts-with "x" and filename.ends-with ".png"): continue
    counter++
    bytes := file.read-contents "$directory/$filename"
    expect-not-null (catch: PngRgba bytes)
  stream.close
  expect counter > 5

test-truncated:
  bytes := create-png
  expect-equals (WIDTH * HEIGHT) (Png bytes).image-data.size
  bytes.size.repeat: | size/int |
    expect-not-null (catch: Png bytes[..size])
    expect-not-null (catch: PngRgba bytes[..size])

test-wrong-height:
  // Fewer lines than announced.
  expect-throw "Not enough image data": Png (with-height create-png (HEIGHT + 1))
  // More lines than announced.
  expect-throw "Too much image data": Png (with-height create-png (HEIGHT - 1))

test-bad-filter:
  expect-throw "Unknown filter type: 9": Png (create-png --filter=9)

test-failing-output:
  [true, false].do: | compression/bool |
    stream := FailingStream 60
    expect-throw "DISK_FULL":
      write-png stream --filter=0 --compression=compression

create-png --filter/int=0 -> ByteArray:
  buffer := io.Buffer
  write-png buffer --filter=filter --compression
  return buffer.bytes

write-png stream --filter/int --compression/bool:
  writer := PngWriter stream WIDTH HEIGHT
      --bit-depth=8
      --color-type=COLOR-TYPE-GRAYSCALE
      --compression=compression
  HEIGHT.repeat: | y/int |
    writer.write-uncompressed
        ByteArray (WIDTH + 1): it == 0 ? filter : y * 10 + it
  writer.close

/// Returns a copy of the PNG with a different height in the header.
with-height png/ByteArray height/int -> ByteArray:
  result := png.copy
  BIG-ENDIAN.put-uint32 result 20 height
  BIG-ENDIAN.put-uint32 result 29 (crc32 result[12..29])
  return result

class FailingStream:
  left_/int := ?

  constructor .left_:

  write data -> int:
    if data.size > left_: throw "DISK_FULL"
    left_ -= data.size
    return data.size
