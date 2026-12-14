import api

proc appendNumberTo(T: typedesc[Leveldb], a0: ptr string, a1: uint64) {.impl: "leveldblogging_appendNumberTo".} =
  a0[].add $a1

proc appendEscapedStringTo(T: typedesc[Leveldb], a0: ptr string, a1: LeveldbSlice) {.impl: "leveldblogging_appendEscapedStringTo".} =
  const hex = "0123456789abcdef"
  for i in 0'u32 ..< a1.size:
    let c = a1.data[i]
    if c >= 0x20 and c <= 0x7e:
      a0[].add char(c)
    else:
      a0[].add "\\x"
      a0[].add hex[int(c shr 4)]
      a0[].add hex[int(c and 15)]

proc numberToString(T: typedesc[Leveldb], a0: uint64): string {.impl: "leveldblogging_numberToString".} =
  var r = ""
  Leveldb.appendNumberTo(addr r, a0)
  r

proc escapeString(T: typedesc[Leveldb], a0: LeveldbSlice): string {.impl: "leveldblogging_escapeString".} =
  var r = ""
  Leveldb.appendEscapedStringTo(addr r, a0)
  r

proc consumeDecimalNumber(T: typedesc[Leveldb], a0: ptr LeveldbSlice, a1: ptr uint64): bool {.impl: "leveldblogging_consumeDecimalNumber".} =
  const kMaxUint64 = not 0'u64
  var v = 0'u64
  var digits = 0
  while a0[].size != 0:
    let c = a0[].data[0]
    if c >= byte('0') and c <= byte('9'):
      inc digits
      let delta = uint64(c - byte('0'))
      if v > kMaxUint64 div 10 or (v == kMaxUint64 div 10 and delta > kMaxUint64 mod 10):
        return false
      v = v * 10 + delta
      ldbRemovePrefix(a0[], 1)
    else:
      break
  a1[] = v
  digits > 0
