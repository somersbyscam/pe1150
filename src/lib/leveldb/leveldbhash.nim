import api

proc hash(T: typedesc[Leveldb], a0: LeveldbBuf, a1: uint32, a2: uint32): uint32 {.impl: "leveldbhash_hash".} =
  let m = 0xc6a4a793'u32
  let r = 24'u32
  let limit = ldbAt(a0, a1)
  var data = a0
  var h = a2 xor (a1 * m)
  while not ldbLess(limit, ldbAt(data, 4)):
    let w = ldbDecodeFixed32(data)
    data = ldbAt(data, 4)
    h = h + w
    h = h * m
    h = h xor (h shr 16)
  let rest = ldbDiff(limit, data)
  if rest == 3:
    h = h + (uint32(data[2]) shl 16)
  if rest >= 2:
    h = h + (uint32(data[1]) shl 8)
  if rest >= 1:
    h = h + uint32(data[0])
    h = h * m
    h = h xor (h shr r)
  h
