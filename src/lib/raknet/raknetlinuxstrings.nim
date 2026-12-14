import api

proc lowerByte(c: uint8): int32 =
  if c - 0x41 < 26: int32(c) + 32 else: int32(c)

proc stricmp(T: typedesc[RakNet], a0: cstring, a1: cstring): int32 {.impl: "raknetlinuxstrings_stricmp".} =
  let a = cast[ptr UncheckedArray[uint8]](a0)
  let b = cast[ptr UncheckedArray[uint8]](a1)
  var i = 0
  while true:
    let ca = lowerByte(a[i])
    let cb = lowerByte(b[i])
    if ca != cb:
      return ca - cb
    if a[i] == 0:
      return 0
    inc i

proc strnicmp(T: typedesc[RakNet], a0: cstring, a1: cstring, a2: uint32): int32 {.impl: "raknetlinuxstrings_strnicmp".} =
  let a = cast[ptr UncheckedArray[uint8]](a0)
  let b = cast[ptr UncheckedArray[uint8]](a1)
  var left = a2
  var i = 0
  while left != 0:
    let ca = lowerByte(a[i])
    let cb = lowerByte(b[i])
    if ca != cb:
      return ca - cb
    if a[i] == 0:
      break
    inc i
    dec left
  0

proc strlwr(T: typedesc[RakNet], a0: ptr char): ptr char {.impl: "raknetlinuxstrings_strlwr".} =
  if a0.isNil:
    return nil
  let s = cast[ptr UncheckedArray[char]](a0)
  var i = 0
  while s[i] != '\0':
    if uint8(s[i]) - 0x41 < 0x1a:
      s[i] = char(uint8(s[i]) + 0x20)
    inc i
  a0
