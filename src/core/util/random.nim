import gamemath
import api

proc gaussPair(self: var Random, a, b, s: var float32) =
  while true:
    let fa = float32(float64(self.genrand_int32()) * 2.3283064365386963e-10)
    a = (fa + -1'f32) + fa
    let fb = float32(float64(self.genrand_int32()) * 2.3283064365386963e-10)
    b = (fb + -1'f32) + fb
    s = b * b + a * a
    if not (1'f32 <= s) and zfNe(s, 0'f32):
      break

proc seedLazy(self: var Random, seed: uint32) =
  self.seed = seed
  self.haveNextNextGaussian = false
  self.nextNextGaussian = 0'f32
  self.mt[0] = seed
  var prev = seed
  for i in 1 .. 397:
    prev = (prev shr 30 xor prev) * 0x6c078965'u32 + uint32(i)
    self.mt[i] = prev
  self.mti = 0x270
  self.initedIdx = 0x18e

proc construct(self: var Random) {.impl: "random_construct".} =
  self.seedLazy(randomDeviceNext())

proc genrand_int32(self: var Random): uint32 {.impl: "random_genrandint32".} =
  let mag01 = Random.genrand_int32
  var i = self.mti
  var lazy = true
  if i >= 0x271:

    self.mt[0] = 0x1571'u32
    self.mt[1] = 0x4d98ee96'u32
    self.mti = 2
    self.mt[2] = 0xaf25f095'u32
    self.mti = 3
    var k = 3
    var j = 2
    while true:
      self.mt[k] = (self.mt[j] shr 30 xor self.mt[j]) * 0x6c078965'u32 + uint32(k)
      j = int(self.mti)
      k = j + 1
      self.mti = int32(k)
      if k >= 0x270:
        break
    self.initedIdx = 0x270
    self.mti = 0
    i = 0
  elif i == 0x270:
    self.mti = 0
    i = 0
  elif i > 0xe2:
    lazy = false
    if i < 0x26f:
      self.mt[i] = mag01[int(self.mt[i + 1] and 1)] xor self.mt[i - 227] xor
        ((self.mt[i + 1] and 0x7ffffffe'u32) or (self.mt[i] and 0x80000000'u32)) shr 1
    else:
      self.mt[623] = mag01[int(self.mt[0] and 1)] xor self.mt[396] xor
        ((self.mt[0] and 0x7ffffffe'u32) or (self.mt[623] and 0x80000000'u32)) shr 1
  if lazy:
    self.mt[i] = mag01[int(self.mt[i + 1] and 1)] xor self.mt[i + 397] xor
      ((self.mt[i + 1] and 0x7ffffffe'u32) or (self.mt[i] and 0x80000000'u32)) shr 1
    let w = int(self.initedIdx)
    if w < 0x270:
      self.mt[w] = (self.mt[w - 1] shr 30 xor self.mt[w - 1]) * 0x6c078965'u32 + uint32(w)
      self.initedIdx = int32(w + 1)
  let idx = int(self.mti)
  self.mti = int32(idx + 1)
  var y = self.mt[idx]
  y = y shr 11 xor y
  y = (y and 0x13a58ad'u32) shl 7 xor y
  y = (y and 0x1df8c'u32) shl 15 xor y
  y shr 18 xor y

proc nextGaussianVec3(self: var Random): Vec3 {.impl: "random_nextGaussianVec3".} =
  var a, b, s: float32
  if self.haveNextNextGaussian:
    self.haveNextNextGaussian = false
    let x = self.nextNextGaussian
    self.gaussPair(a, b, s)
    let m = sqrt((ln(s) * -2'f32) / s)
    self.nextNextGaussian = b * m

    self.haveNextNextGaussian = false
    return Vec3(x: x, y: a * m, z: b * m)
  self.gaussPair(a, b, s)
  let m1 = sqrt((ln(s) * -2'f32) / s)
  let y = b * m1
  self.nextNextGaussian = y
  self.haveNextNextGaussian = false
  var c, d, s2: float32
  self.gaussPair(c, d, s2)
  let x = m1 * a
  let m2 = sqrt((ln(s2) * -2'f32) / s2)
  self.nextNextGaussian = d * m2
  self.haveNextNextGaussian = true
  Vec3(x: x, y: y, z: c * m2)
