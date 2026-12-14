import api

proc nonNumericHostString(T: typedesc[RakNet], a0: cstring): bool {.impl: "raknetraknettypes_nonNumericHostString".} =
  let s = cast[ptr UncheckedArray[char]](a0)
  var i = 0
  while s[i] != '\0':
    let c = uint8(s[i])
    if (c + 0x99) < 0x14 or (c + 0xbf) < 0x1a:
      return true
    inc i
  false
