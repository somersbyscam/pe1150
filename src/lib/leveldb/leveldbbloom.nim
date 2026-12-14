import api

proc newBloomFilterPolicy(T: typedesc[Leveldb], a0: int32): LeveldbFilterPolicy {.impl: "leveldbbloom_newBloomFilterPolicy".} =
  var k = uint32(cast[uint64](ftoi64(float64(a0) * 0.69'f64)) and 0xffffffff'u64)
  if k == 0:
    k = 1
  if k > 30:
    k = 30
  LeveldbBloomFilterPolicy(bitsPerKey: cast[uint32](a0), k: k)
