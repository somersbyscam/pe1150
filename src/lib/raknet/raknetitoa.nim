import api

proc itoa(T: typedesc[RakNet], a0: int32, a1: ptr char, a2: int32): ptr char {.impl: "raknetitoa_itoa".} =
  let digits = "0123456789abcdef"
  let dst = cast[ptr UncheckedArray[char]](a1)
  if uint32(a2) - 2 < 0xf:
    var rest = a0
    var pos = 0
    while true:
      let quotient = rest div a2
      let remainder = rest mod a2
      dst[pos] = digits[int(if remainder > 0: remainder else: -remainder)]
      inc pos
      rest = quotient
      if quotient == 0:
        break
    if a0 < 0 and a2 == 10:
      dst[pos] = '-'
      inc pos
    dst[pos] = '\0'
    var hi = pos - 1
    var lo = 0
    while lo < hi:
      let c = dst[lo]
      dst[lo] = dst[hi]
      dst[hi] = c
      inc lo
      dec hi
  else:
    dst[0] = '\0'
  a1
