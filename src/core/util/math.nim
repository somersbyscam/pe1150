import api

staticinit 826:

  construct(Math.mRandom)

proc random(T: typedesc[Math]): float32 {.impl: "math_random".} =
  float32(float64(Math.mRandom.genrand_int32()) * 2.3283064365386963e-10)

proc random(T: typedesc[Math], bound: int32): uint32 {.impl: "math_randomV2".} =
  if bound != 0:
    result = Math.mRandom.genrand_int32() mod cast[uint32](bound)

proc nextInt(T: typedesc[Math], random: var Random, lo: int32, hi: int32): int32 {.impl: "math_nextInt".} =
  result = lo
  if hi -% lo != 0 and lo <= hi:
    let span = cast[uint32](hi -% lo) + 1
    var r = 0'u32
    if span != 0:
      r = random.genrand_int32() mod span
    result = lo +% cast[int32](r)

proc nextFloat(T: typedesc[Math], random: var Random, lo: float32, hi: float32): float32 {.impl: "math_nextFloat".} =
  result = lo
  if not (lo >= hi):
    let r = random.genrand_int32()
    result = lo + (hi - lo) * float32(float64(r) * 2.3283064365386963e-10)

proc nextDouble(T: typedesc[Math], random: var Random, lo: float64, hi: float64): float64 {.impl: "math_nextDouble".} =
  result = lo
  if not (lo >= hi):
    let r = random.genrand_int32()
    result = lo + (hi - lo) * 2.3283064365386963e-10 * float64(r)
