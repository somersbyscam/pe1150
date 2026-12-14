import gamemath
import api

template st*(x: untyped, T: typedesc): untyped =
  x

proc putFloat4*(c: MceShaderConstantFloat4, a, b, d, e: float32) =
  let p = cast[ptr UncheckedArray[float32]](c.data)
  p[0] = a
  p[1] = b
  p[2] = d
  p[3] = e
  c.dirty = true

proc putColor*(c: MceShaderConstantFloat4, v: Color) =
  c.putFloat4(v.r, v.g, v.b, v.a)

proc putVec4*(c: MceShaderConstantFloat4, v: Vec4) =
  c.putFloat4(v.x, v.y, v.z, v.w)

proc putFloat2*(c: MceShaderConstantFloat2, a, b: float32) =
  let p = cast[ptr UncheckedArray[float32]](c.data)
  p[0] = a
  p[1] = b
  c.dirty = true

template syncEntityConstants*(buffers: ref MceGlobalConstantBuffers) =
  buffers.entityConstants.sync(MceRenderContextImmediate.get()[])

proc translatePos*(m: var Matrix, x, y, z: float32) =
  for i in 0 .. 3:
    m.m[12 + i] = y * m.m[4 + i] + m.m[12 + i] + z * m.m[8 + i] + x * m.m[i]

proc matMultiply*(a, b: Matrix): Matrix =
  for j in 0 .. 3:
    for i in 0 .. 3:

      result.m[j * 4 + i] = a.m[8 + i] * b.m[j * 4 + 2] + a.m[i] * b.m[j * 4] +
        a.m[12 + i] * b.m[j * 4 + 3] + a.m[4 + i] * b.m[j * 4 + 1]

proc seededRandom*(seed: uint32): Random =
  result.seed = seed
  result.mt[0] = seed
  for i in 1 .. 397:
    result.mt[i] = (result.mt[i - 1] shr 30 xor result.mt[i - 1]) * 0x6c078965'u32 + uint32(i)
  result.mti = 624
  result.initedIdx = 398

proc nextFloat01*(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc nextGaussian*(r: var Random): float32 =
  if r.haveNextNextGaussian:
    r.haveNextNextGaussian = false
    return r.nextNextGaussian
  var first: float32
  var second: float32
  var sumSq: float32
  while true:
    while true:
      let a = r.nextFloat01()
      first = a + -1'f32 + a
      let b = r.nextFloat01()
      second = b + -1'f32 + b
      sumSq = second * second + first * first
      if not (1'f32 <= sumSq):
        break
    if zfNe(sumSq, 0'f32):
      break
  let factor = sqrt((ln(sumSq) * -2'f32) / sumSq)
  r.nextNextGaussian = second * factor
  r.haveNextNextGaussian = true
  first * factor
