import api

proc seededRandom*(seed: uint32): Random {.raises: [].} =
  result.seed = seed
  result.mt[0] = seed
  for i in 1 .. 397:
    result.mt[i] = ((result.mt[i - 1] shr 30) xor result.mt[i - 1]) * 0x6c078965'u32 + uint32(i)
  result.mti = 0x270
  result.haveNextNextGaussian = false
  result.nextNextGaussian = 0.0'f32
  result.initedIdx = 0x18e
