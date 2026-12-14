import api

func gammaLane(a0, a1, a2, a3: float32): float32 =
  let sum = (a3 * a3 + (a2 * a2 + a0 * a0)) + a1 * a1

  let y = cast[float32](0x5f375a86'u32 - (cast[uint32](0.25'f32 * sum) shr 1))
  let z = (1.5'f32 - sum * 0.125'f32 * y * y) * y
  let r = rcpss(z)
  (1'f32 - z * r) * r + r

proc gammaCorrectedAverage(T: typedesc[GlobalScope], a0: Vec4, a1: Vec4, a2: Vec4, a3: Vec4): Vec4 {.impl: "gammacorrection_gammaCorrectedAverage".} =
  Vec4(x: gammaLane(a0.x, a1.x, a2.x, a3.x), y: gammaLane(a0.y, a1.y, a2.y, a3.y),
       z: gammaLane(a0.z, a1.z, a2.z, a3.z), w: gammaLane(a0.w, a1.w, a2.w, a3.w))
