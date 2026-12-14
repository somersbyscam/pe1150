import api

func fastInvSqrt(s: float32): float32 =
  let y0 = cast[float32](0x5f3759df'i32 - (cast[int32](s) shr 1))
  (1.5'f32 - ((s * 0.5'f32) * y0) * y0) * y0

proc setPlane(self: var Frustum, i: int, x, y, z, d: float32) =
  let k = fastInvSqrt(z * z + x * x + y * y)
  self.planes[i][0] = x * k
  self.planes[i][1] = y * k
  self.planes[i][2] = z * k
  self.planes[i][3] = d * k

proc getFrustum(T: typedesc[Frustum], view: Matrix, projection: Matrix, world: Matrix): ptr Frustum {.impl: "frustum_getFrustum".} =
  Frustum.mFrustum.calculateFrustum(view, projection, world)
  addr Frustum.mFrustum

proc calculateFrustum(self: var Frustum, view: Matrix, projection: Matrix, world: Matrix) {.impl: "frustum_calculateFrustum".} =
  let vp = glmMul(view, projection)
  self.calculateFrustum(glmMul(vp, world))

proc getFrustum(T: typedesc[Frustum], clip: Matrix): ptr Frustum {.impl: "frustum_getFrustumV2".} =
  Frustum.mFrustum.calculateFrustum(clip)
  addr Frustum.mFrustum

proc calculateFrustum(self: var Frustum, clip: Matrix) {.impl: "frustum_calculateFrustumV2".} =
  let m = clip.m
  self.setPlane(0, m[3] - m[0], m[7] - m[4], m[11] - m[8], m[15] - m[12])
  self.setPlane(1, m[0] + m[3], m[4] + m[7], m[8] + m[11], m[12] + m[15])
  self.setPlane(2, m[1] + m[3], m[5] + m[7], m[9] + m[11], m[13] + m[15])
  self.setPlane(3, m[3] - m[1], m[7] - m[5], m[11] - m[9], m[15] - m[13])
  self.setPlane(4, m[3] - m[2], m[7] - m[6], m[11] - m[10], m[15] - m[14])
  self.setPlane(5, m[2] + m[3], m[6] + m[7], m[10] + m[11], m[14] + m[15])

proc normalizePlane(self: var Frustum, planes: ptr float32, side: int32) {.impl: "frustum_normalizePlane".} =
  let p = cast[ptr UncheckedArray[float32]](planes)
  let o = int(side) * 16
  let k = fastInvSqrt(p[o + 2] * p[o + 2] + p[o] * p[o] + p[o + 1] * p[o + 1])
  p[o] = p[o] * k
  p[o + 1] = p[o + 1] * k
  p[o + 2] = p[o + 2] * k
  p[o + 3] = p[o + 3] * k
