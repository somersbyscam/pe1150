import api
from gamemath import sqrt

proc unit(x, y, z: float32): Vec3 =
  let length = sqrt((z * z + x * x) + y * y)
  if length >= cast[float32](0x38d1b717'u32):
    let inv = 1.0'f32 / length
    Vec3(x: x * inv, y: y * inv, z: z * inv)
  else:
    Vec3.ZERO

proc construct(self: var ScreenCuller, a0: Vec3, a1: Vec3, a2: Vec3, a3: Vec3, a4: Vec3) {.impl: "screenculler_construct".} =
  construct(self.frustum)
  let n1 = unit(a1.x - a0.x, a1.y - a0.y, a1.z - a0.z)
  let n2 = unit(a2.x - a0.x, a2.y - a0.y, a2.z - a0.z)
  let n3 = unit(a3.x - a0.x, a3.y - a0.y, a3.z - a0.z)
  let n4 = unit(a4.x - a0.x, a4.y - a0.y, a4.z - a0.z)
  let c1 = unit(n2.y * n1.z - n2.z * n1.y, n2.z * n1.x - n2.x * n1.z, n2.x * n1.y - n2.y * n1.x)
  let c2 = unit(n3.y * n2.z - n3.z * n2.y, n3.z * n2.x - n2.z * n3.x, n2.y * n3.x - n2.x * n3.y)
  let c3 = unit(n4.y * n3.z - n4.z * n3.y, n4.z * n3.x - n3.z * n4.x, n3.y * n4.x - n3.x * n4.y)
  let c4 = unit(n4.z * n1.y - n4.y * n1.z, n1.z * n4.x - n4.z * n1.x, n4.y * n1.x - n4.x * n1.y)
  self.frustum.setupFrustum(FrustumDataFrustumSide(2), c1, -((c1.z * a1.z + c1.y * a1.y) + c1.x * a1.x))
  self.frustum.setupFrustum(FrustumDataFrustumSide(0), c2, -((c2.z * a2.z + c2.y * a2.y) + c2.x * a2.x))
  self.frustum.setupFrustum(FrustumDataFrustumSide(3), c3, -((c3.z * a3.z + c3.y * a3.y) + c3.x * a3.x))
  self.frustum.setupFrustum(FrustumDataFrustumSide(1), c4, -((c4.z * a4.z + c4.y * a4.y) + c4.x * a4.x))
  self.frustum.setupFrustum(FrustumDataFrustumSide(4), Vec3(x: 0, y: 0, z: 1), cast[float32](0x7f7fffff'u32))
  self.frustum.setupFrustum(FrustumDataFrustumSide(5), Vec3(x: 0, y: 0, z: -1), cast[float32](0x7f7fffff'u32))
