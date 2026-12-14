import api

proc destruct(self: LeveldbBloomFilterPolicy) {.impl: "leveldbbloomfilterpolicy_destruct".} =
  LeveldbFilterPolicy_destruct(self)

proc name(self: LeveldbBloomFilterPolicy): cstring {.impl: "leveldbbloomfilterpolicy_name".} =
  "leveldb.BuiltinBloomFilter2"

proc createFilter(self: LeveldbBloomFilterPolicy, a0: ptr UncheckedArray[LeveldbSlice], a1: int32, a2: ptr string) {.impl: "leveldbbloomfilterpolicy_createFilter".} =
  var bits = cast[uint32](a1) * self.bitsPerKey
  if bits < 64:
    bits = 64
  let bytes = (bits + 7) shr 3
  bits = bytes shl 3
  let initSize = a2[].len
  a2[].setLen(initSize + int(bytes))
  for i in initSize ..< initSize + int(bytes):
    a2[][i] = '\0'
  a2[].add char(byte(self.k))
  for i in 0 ..< int(a1):
    var h = Leveldb.hash(a0[i].data, a0[i].size, 0xbc9f1d34'u32)
    let delta = (h shr 17) or (h shl 15)
    for j in 0'u32 ..< self.k:
      let bitpos = h mod bits
      let idx = initSize + int(bitpos shr 3)
      a2[][idx] = char(byte(a2[][idx]) or byte(1'u32 shl (bitpos and 7)))
      h = h + delta

proc keyMayMatch(self: LeveldbBloomFilterPolicy, a0: LeveldbSlice, a1: LeveldbSlice): bool {.impl: "leveldbbloomfilterpolicy_keyMayMatch".} =
  let len = a1.size
  if len < 2:
    return false
  let bits = (len - 1) * 8
  let k = uint32(cast[int32](cast[int8](a1.data[len - 1])))
  if k > 30:
    return true
  var h = Leveldb.hash(a0.data, a0.size, 0xbc9f1d34'u32)
  let delta = (h shr 17) or (h shl 15)
  for j in 0'u32 ..< k:
    let bitpos = h mod bits
    if (a1.data[bitpos shr 3] and byte(1'u32 shl (bitpos and 7))) == 0:
      return false
    h = h + delta
  true
