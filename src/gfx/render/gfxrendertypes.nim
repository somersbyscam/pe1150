import api

func cvttss2siLow32*(f: float32): uint32 =
  if f > -9.223372036854775808e18'f32 and f < 9.223372036854775808e18'f32:
    uint32(cast[uint64](int64(f)) and 0xffffffff'u64)
  else:
    0'u32

func cvttss2si32*(f: float32): int32 =
  if f >= -2147483648.0'f32 and f < 2147483648.0'f32: int32(f) else: low(int32)
