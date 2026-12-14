import api

func cubeIn(self: FrustumData, x0, y0, z0, x1, y1, z1: float32): bool =
  for i in 0 ..< 5:
    let a = self.planes[i][0]
    let b = self.planes[i][1]
    let c = self.planes[i][2]
    let d = self.planes[i][3]
    let ax0 = x0 * a
    let by0 = y0 * b
    let s1 = ax0 + by0
    let base = d + z0 * c
    if not (base + s1 > 0'f32):
      let ax1 = a * x1
      let s2 = by0 + ax1
      if not (base + s2 > 0'f32):
        let by1 = y1 * b
        let s3 = ax0 + by1
        if not (base + s3 > 0'f32):
          let s4 = by1 + ax1
          if not (base + s4 > 0'f32):
            let cz1 = c * z1
            if not (s1 + d + cz1 > 0'f32) and not (s2 + d + cz1 > 0'f32) and not (s3 + d + cz1 > 0'f32) and not (s4 + d + cz1 > 0'f32):
              return false
  true

proc construct(self: var FrustumData) {.impl: "frustumdata_construct".} =
  self = FrustumData()

proc setupFrustum(self: var FrustumData, side: FrustumDataFrustumSide, normal: Vec3, distance: float32) {.impl: "frustumdata_setupFrustum".} =
  let i = int32(side)
  if i < 0 or i >= 16:
    return
  self.planes[i][0] = normal.x
  self.planes[i][1] = normal.y
  self.planes[i][2] = normal.z
  self.planes[i][3] = distance

proc pointInFrustum(self: FrustumData, point: Vec3): bool {.impl: "frustumdata_pointInFrustum".} =
  let p = self.planes
  for i in 0 ..< 5:
    if not (0'f32 < p[i][2] * point.z + p[i][0] * point.x + p[i][1] * point.y + p[i][3]):
      return false
  true

proc sphereInFrustum(self: FrustumData, center: Vec3, radius: float32): bool {.impl: "frustumdata_sphereInFrustum".} =
  let p = self.planes
  let r = -radius
  for i in 0 ..< 5:
    if not (r < p[i][2] * center.z + p[i][0] * center.x + p[i][1] * center.y + p[i][3]):
      return false
  true

proc cubeInFrustum(self: FrustumData, min: Vec3, max: Vec3): bool {.impl: "frustumdata_cubeInFrustum".} =
  self.cubeIn(min.x, min.y, min.z, max.x, max.y, max.z)

proc cubeInFrustum(self: FrustumData, box: AABB): bool {.impl: "frustumdata_cubeInFrustumV2".} =
  self.cubeIn(box.min.x, box.min.y, box.min.z, box.max.x, box.max.y, box.max.z)
