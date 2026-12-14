import gamemath
import api
import core/util/coreutiltext

func sgn(v: float32): float32 =
  if 0'f32 < v: 1'f32 elif v < 0'f32: -1'f32 else: 0'f32

func trunc32(v: float32): int32 =
  if v >= -2147483648'f32 and v < 2147483648'f32: ftoi(v) else: int32.low

func sinIdx(v: float32): int =
  int(cast[uint32](trunc32(v)) and 0xffff'u32)

proc construct(self: var Vec3, pos: BlockPos) {.impl: "vec3_construct".} =
  self.x = float32(pos.x)
  self.y = float32(pos.y)
  self.z = float32(pos.z)

proc construct(self: var Vec3, pos: Pos) {.impl: "vec3_constructV2".} =
  self.x = float32(pos.x)
  self.y = float32(pos.y)
  self.z = float32(pos.z)

proc minComponent(self: Vec3): float32 {.impl: "vec3_minComponent".} =
  minss(minss(self.x, self.y), self.z)

proc maxComponent(self: Vec3): float32 {.impl: "vec3_maxComponent".} =
  maxss(maxss(self.x, self.y), self.z)

proc clamp(T: typedesc[Vec3], v: Vec3, lo: Vec3, hi: Vec3): Vec3 {.impl: "vec3_clamp".} =
  result.x = if hi.x < v.x: hi.x else: maxss(v.x, lo.x)
  result.y = if hi.y < v.y: hi.y else: maxss(v.y, lo.y)
  result.z = if hi.z < v.z: hi.z else: maxss(v.z, lo.z)

proc isNan(self: Vec3): bool {.impl: "vec3_isNan".} =
  false

proc clampAlongNormal(T: typedesc[Vec3], v: Vec3, normal: Vec3, lo: Vec3, hi: Vec3, outPos: var Vec3): bool {.impl: "vec3_clampAlongNormal".} =
  let cx = if hi.x < v.x: hi.x else: maxss(v.x, lo.x)
  let cy = if hi.y < v.y: hi.y else: maxss(v.y, lo.y)
  let cz = if hi.z < v.z: hi.z else: maxss(v.z, lo.z)
  if zfEq(cx, v.x) and zfEq(cy, v.y) and zfEq(cz, v.z):
    outPos = v
    return true
  let dx = cx - v.x
  let dy = cy - v.y
  if zfNe(dx, 0'f32) and sgn(normal.x) != sgn(dx):
    return false
  if zfNe(dy, 0'f32) and sgn(normal.y) != sgn(dy):
    return false
  let dz = cz - v.z
  if zfNe(dz, 0'f32) and sgn(normal.z) != sgn(dz):
    return false
  let ty = dy / normal.y
  let tx = dx / normal.x
  let t = maxss(maxss(dz / normal.z, ty), tx)
  let px = normal.x * t + v.x
  let py = normal.y * t + v.y
  let pz = t * normal.z + v.z
  let qx = if hi.x < px: hi.x else: maxss(px, lo.x)
  let qy = if hi.y < py: hi.y else: maxss(lo.y, py)
  let qz = if hi.z < pz: hi.z else: maxss(lo.z, pz)
  let ex = px - qx
  let ey = py - qy
  let ez = pz - qz
  if 0.01'f32 < sqrt(ez * ez + ex * ex + ey * ey):
    return false
  outPos = Vec3(x: px, y: py, z: pz)
  true

proc directionFromRotation(T: typedesc[Vec3], rot: Vec2): Vec3 {.impl: "vec3_directionFromRotation".} =
  Vec3.directionFromRotation(rot.x, rot.y)

proc directionFromRotation(T: typedesc[Vec3], pitch: float32, yaw: float32): Vec3 {.impl: "vec3_directionFromRotationV2".} =
  let a = (-(yaw * Math.DEGRAD) - Math.PI) * Math.mSinScale
  let b = Math.DEGRAD * pitch * Math.mSinScale
  let c = -Math.mSin[sinIdx(16384'f32 - b)]
  let y = Math.mSin[sinIdx(-b)]
  let cz = Math.mSin[sinIdx(a + 16384'f32)]
  Vec3(x: Math.mSin[sinIdx(a)] * c, y: y, z: c * cz)

proc toString(self: Vec3): string {.impl: "vec3_toString".} =
  "Vec3(" & streamFloat(self.x) & "," & streamFloat(self.y) & "," & streamFloat(self.z) & ")"

proc toJsonString(self: Vec3): string {.impl: "vec3_toJsonString".} =
  "[" & streamFloat(self.x) & ", " & streamFloat(self.y) & ", " & streamFloat(self.z) & "]"

proc xz(self: Vec3): Vec3 {.impl: "vec3_xz".} =
  Vec3(x: self.x, y: 0'f32, z: self.z)

proc rotationFromDirection(T: typedesc[Vec3], dir: Vec3): Vec2 {.impl: "vec3_rotationFromDirection".} =
  let scale = 1.0'f64 / float64(Math.PI)
  let yaw = float32(arctan2(float64(dir.z), float64(dir.x)) * 180.0'f64 * scale) + -90.0'f32
  let horiz = sqrt(dir.z * dir.z + dir.x * dir.x)
  let pitch = float32(180.0'f64 * arctan2(float64(dir.y), float64(horiz)) * scale)
  Vec2(x: -pitch, y: yaw)
