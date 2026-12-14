import gamemath
import std/strutils
import api
import core/util/coreutiltext

func isZero(a: AABB): bool =
  zfEq(a.min.x, 0'f32) and zfEq(a.min.y, 0'f32) and zfEq(a.min.z, 0'f32) and
    zfEq(a.max.x, 0'f32) and zfEq(a.max.y, 0'f32) and zfEq(a.max.z, 0'f32)

func box(x0, y0, z0, x1, y1, z1: float32): AABB =
  result.min = Vec3(x: x0, y: y0, z: z0)
  result.max = Vec3(x: x1, y: y1, z: z1)
  result.empty = isZero(result)

func clipAxis(lo, hi, otherLo, otherHi, delta: float32, oneWay: bool): float32 =
  result = delta
  let front = hi - otherLo

  if not (front > 0'f32):
    result = if 0'f32 < front - delta: front else: delta
  else:
    let back = lo - otherHi
    if back >= 0'f32:
      result = if back - delta < 0'f32: back else: delta
    elif not oneWay:
      let b = minss(back, 0'f32)
      result = if front < -b: front else: b

func gapSqr(lo, hi, otherLo, otherHi: float32): float32 =
  if lo <= otherHi:
    if hi < otherLo:
      let d = otherLo - hi
      result = d * d
  else:
    let d = otherHi - lo
    result = d * d

func comp(v: Vec3, axis: int32): float32 =
  if axis == 2: v.z elif axis == 1: v.y else: v.x

func sqrDist(p, a: Vec3): float32 =
  (p.z - a.z) * (p.z - a.z) + (p.x - a.x) * (p.x - a.x) + (p.y - a.y) * (p.y - a.y)

proc construct(self: var AABB) {.impl: "aabb_construct".} =
  self.min = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  self.max = Vec3(x: 1'f32, y: 1'f32, z: 1'f32)
  self.empty = false

proc construct(self: var AABB, x0: float32, y0: float32, z0: float32, x1: float32, y1: float32, z1: float32) {.impl: "aabb_constructV2".} =
  self = box(x0, y0, z0, x1, y1, z1)

proc construct(self: var AABB, min: Vec3, max: Vec3) {.impl: "aabb_constructV3".} =
  self.min = min
  self.max = max
  self.empty = isZero(self)

proc construct(self: var AABB, min: Vec3, size: float32) {.impl: "aabb_constructV4".} =
  self = box(min.x, min.y, min.z, min.x + size, min.y + size, size + min.z)

proc set(self: var AABB, min: Vec3, max: Vec3) {.impl: "aabb_set".} =
  self.min = min
  self.max = max
  self.empty = isZero(self)

proc fromPoints(self: var AABB, a: Vec3, b: Vec3) {.impl: "aabb_fromPoints".} =
  self.min.x = if a.x <= b.x: a.x else: b.x
  self.min.y = if a.y <= b.y: a.y else: b.y
  self.min.z = if a.z <= b.z: a.z else: b.z
  self.max.x = if b.x <= a.x: a.x else: b.x
  self.max.y = if b.y <= a.y: a.y else: b.y
  self.max.z = if b.z <= a.z: a.z else: b.z

proc expand(self: var AABB, v: Vec3) {.impl: "aabb_expand".} =
  self.min.x = if self.min.x <= v.x: self.min.x else: v.x
  self.min.y = if self.min.y <= v.y: self.min.y else: v.y
  self.min.z = if self.min.z <= v.z: self.min.z else: v.z
  self.max.x = if v.x <= self.max.x: self.max.x else: v.x
  self.max.y = if v.y <= self.max.y: self.max.y else: v.y
  self.max.z = if v.z <= self.max.z: self.max.z else: v.z

proc expanded(self: AABB, v: Vec3): AABB {.impl: "aabb_expanded".} =
  result.min = self.min
  result.max = self.max
  if v.x < 0'f32: result.min.x = v.x + result.min.x
  elif 0'f32 < v.x: result.max.x = v.x + result.max.x
  if v.y < 0'f32: result.min.y = v.y + result.min.y
  elif 0'f32 < v.y: result.max.y = v.y + result.max.y
  if v.z < 0'f32: result.min.z = v.z + result.min.z
  elif 0'f32 < v.z: result.max.z = v.z + result.max.z

  result.empty = isZero(self)

proc translated(self: AABB, v: Vec3): AABB {.impl: "aabb_translated".} =
  box(v.x + self.min.x, v.y + self.min.y, v.z + self.min.z,
      v.x + self.max.x, v.y + self.max.y, v.z + self.max.z)

proc merge(self: AABB, other: AABB): AABB {.impl: "aabb_merge".} =
  box(minss(other.min.x, self.min.x), minss(other.min.y, self.min.y), minss(other.min.z, self.min.z),
      maxss(other.max.x, self.max.x), maxss(other.max.y, self.max.y), maxss(other.max.z, self.max.z))

proc grow(self: AABB, v: Vec3): AABB {.impl: "aabb_grow".} =
  box(self.min.x - v.x, self.min.y - v.y, self.min.z - v.z,
      v.x + self.max.x, v.y + self.max.y, v.z + self.max.z)

proc cloneMove(self: AABB, v: Vec3): AABB {.impl: "aabb_cloneMove".} =
  box(v.x + self.min.x, v.y + self.min.y, v.z + self.min.z,
      v.x + self.max.x, v.y + self.max.y, v.z + self.max.z)

proc clipCollide(self: AABB, other: AABB, velocity: Vec3, oneWay: bool, penetration: ptr float32): Vec3 {.impl: "aabb_clipCollide".} =
  if penetration != nil:
    penetration[] = 0'f32
  result = velocity
  var sign, dist, pen: array[3, float32]
  var separated = 0
  var sepAxis = 0'i32
  var minPen = 3.4028234663852886e38'f32
  for i in 0'i32 ..< 3'i32:
    var cur: float32
    var zero = false
    let d = comp(other.max, i) - comp(self.min, i)
    let dc = maxss(d, 0'f32)
    if zfEq(dc, 0'f32):
      pen[i] = 0'f32
      dist[i] = d
      sign[i] = -1'f32
      zero = true
    else:
      let e = comp(self.max, i) - comp(other.min, i)
      let ec = maxss(e, 0'f32)
      if zfEq(ec, 0'f32):
        pen[i] = 0'f32
        dist[i] = e
        sign[i] = 1'f32
        zero = true
      elif ec <= dc:
        dist[i] = ec
        pen[i] = ec
        sign[i] = 1'f32
        cur = ec
      else:
        dist[i] = dc
        pen[i] = dc
        sign[i] = -1'f32
        cur = dc
    if zero:
      if separated > 0:
        return
      inc separated
      sepAxis = i
      cur = 0'f32
    if not (minPen <= cur):
      minPen = pen[i]
  if penetration != nil:
    penetration[] = minPen
  var axis: int32
  var value: float32
  if separated == 0:
    if oneWay:
      return
    let lower = if not (pen[1] >= pen[0]): 1'i32 else: 0'i32
    axis = if pen[lower] <= pen[2]: lower else: 2'i32
    value = sign[axis] * pen[axis]
  else:
    axis = sepAxis
    if not (dist[axis] - comp(velocity, axis) * sign[axis] > 0'f32):
      return
    value = sign[axis] * dist[axis]
  if axis == 2: result.z = value
  elif axis == 1: result.y = value
  else: result.x = value

proc clipAxisCollide(self: AABB, other: AABB, delta: float32, axis: int32, oneWay: bool): float32 {.impl: "aabb_clipAxisCollide".} =
  let a1 = (axis +% 1) mod 3
  let a2 = (axis +% 2) mod 3
  if comp(self.min, a1) < comp(other.max, a1) and not (comp(other.min, a1) >= comp(self.max, a1)) and
      comp(self.min, a2) < comp(other.max, a2) and not (comp(other.min, a2) >= comp(self.max, a2)):
    clipAxis(comp(self.min, axis), comp(self.max, axis), comp(other.min, axis), comp(other.max, axis), delta, oneWay)
  else:
    delta

proc clipXCollide(self: AABB, other: AABB, delta: float32, oneWay: bool): float32 {.impl: "aabb_clipXCollide".} =
  if other.max.y > self.min.y and not (other.min.y >= self.max.y) and
      other.max.z > self.min.z and not (other.min.z >= self.max.z):
    clipAxis(self.min.x, self.max.x, other.min.x, other.max.x, delta, oneWay)
  else:
    delta

proc clipYCollide(self: AABB, other: AABB, delta: float32, oneWay: bool): float32 {.impl: "aabb_clipYCollide".} =
  if other.max.z > self.min.z and not (other.min.z >= self.max.z) and
      other.max.x > self.min.x and not (other.min.x >= self.max.x):
    clipAxis(self.min.y, self.max.y, other.min.y, other.max.y, delta, oneWay)
  else:
    delta

proc clipZCollide(self: AABB, other: AABB, delta: float32, oneWay: bool): float32 {.impl: "aabb_clipZCollide".} =
  if other.max.x > self.min.x and not (other.min.x >= self.max.x) and
      other.max.y > self.min.y and not (other.min.y >= self.max.y):
    clipAxis(self.min.z, self.max.z, other.min.z, other.max.z, delta, oneWay)
  else:
    delta

proc intersects(self: AABB, other: AABB): bool {.impl: "aabb_intersects".} =
  other.max.x > self.min.x and not (other.min.x >= self.max.x) and
    other.max.y > self.min.y and not (other.min.y >= self.max.y) and
    other.max.z > self.min.z and not (other.min.z >= self.max.z)

proc intersectsInner(self: AABB, other: AABB): bool {.impl: "aabb_intersectsInner".} =
  other.max.x >= self.min.x and not (other.min.x > self.max.x) and
    other.max.y >= self.min.y and not (other.min.y > self.max.y) and
    other.max.z >= self.min.z and not (other.min.z > self.max.z)

proc getSmallestAxisOut(self: AABB, other: AABB): Vec3 {.impl: "aabb_getSmallestAxisOut".} =
  if not (other.max.x > self.min.x) or other.min.x >= self.max.x or
      not (other.max.y > self.min.y) or other.min.y >= self.max.y or
      not (other.max.z > self.min.z) or other.min.z >= self.max.z:
    return Vec3.ZERO
  var ax = other.max.x - self.min.x
  var ay = other.max.y - self.min.y
  var az = other.max.z - self.min.z
  var bx = other.min.x - self.max.x
  var by = other.min.y - self.max.y
  var bz = other.min.z - self.max.z
  if abs(ay) <= abs(ax) or abs(az) <= abs(ax):
    if abs(ax) <= abs(az) or abs(ay) <= abs(az):
      ax = 0'f32
      az = 0'f32
    else:
      ax = 0'f32
      ay = 0'f32
  else:
    ay = 0'f32
    az = 0'f32
  if abs(by) <= abs(bx) or abs(bz) <= abs(bx):
    if not (abs(bz) >= abs(bx)) and not (abs(bz) >= abs(by)):
      bx = 0'f32
      by = 0'f32
    else:
      bx = 0'f32
      bz = 0'f32
  else:
    by = 0'f32
    bz = 0'f32
  if not (az * az + ax * ax + ay * ay >= bz * bz + bx * bx + by * by):
    Vec3(x: ax, y: ay, z: az)
  else:
    Vec3(x: bx, y: by, z: bz)

proc axisInside(self: AABB, other: AABB, axis: Vec3): Vec3 {.impl: "aabb_axisInside".} =
  if not (axis.x <= 0'f32):
    result.x = self.max.x - other.min.x
  elif not (axis.x >= 0'f32):
    result.x = self.min.x - other.max.x
  elif not (axis.y <= 0'f32):
    result.y = self.max.y - other.min.y
  elif not (axis.y >= 0'f32):
    result.y = self.min.y - other.max.y
  elif not (axis.z <= 0'f32):
    result.z = self.max.z - other.min.z
  elif not (axis.z >= 0'f32):
    result.z = self.min.z - other.max.z

proc distanceTo(self: AABB, v: Vec3): float32 {.impl: "aabb_distanceTo".} =
  let c = Vec3.clamp(v, self.min, self.max)
  sqrt((v.z - c.z) * (v.z - c.z) + (v.x - c.x) * (v.x - c.x) + (v.y - c.y) * (v.y - c.y))

proc distanceToSqr(self: AABB, v: Vec3): float32 {.impl: "aabb_distanceToSqr".} =
  let c = Vec3.clamp(v, self.min, self.max)
  (v.z - c.z) * (v.z - c.z) + (v.x - c.x) * (v.x - c.x) + (v.y - c.y) * (v.y - c.y)

proc distanceTo(self: AABB, other: AABB): float32 {.impl: "aabb_distanceToV2".} =
  sqrt(gapSqr(self.min.x, self.max.x, other.min.x, other.max.x) +
    gapSqr(self.min.y, self.max.y, other.min.y, other.max.y) +
    gapSqr(self.min.z, self.max.z, other.min.z, other.max.z))

proc distanceToSqr(self: AABB, other: AABB): float32 {.impl: "aabb_distanceToSqrV2".} =
  gapSqr(self.min.x, self.max.x, other.min.x, other.max.x) +
    gapSqr(self.min.y, self.max.y, other.min.y, other.max.y) +
    gapSqr(self.min.z, self.max.z, other.min.z, other.max.z)

proc intersects(self: AABB, a: Vec3, b: Vec3): bool {.impl: "aabb_intersectsV2".} =
  let hx = (b.x - a.x) * 0.5'f32
  let ex = (self.max.x - self.min.x) * 0.5'f32
  let cx = (self.min.x + self.max.x) * -0.5'f32 + a.x + hx
  let ahx = abs(hx)
  if abs(cx) > ex + ahx: return false
  let hy = (b.y - a.y) * 0.5'f32
  let ey = (self.max.y - self.min.y) * 0.5'f32
  let cy = (self.min.y + self.max.y) * -0.5'f32 + a.y + hy
  let ahy = abs(hy)
  if abs(cy) > ey + ahy: return false
  let hz = (b.z - a.z) * 0.5'f32
  let ez = (self.max.z - self.min.z) * 0.5'f32
  let cz = (self.min.z + self.max.z) * -0.5'f32 + a.z + hz
  let ahz = abs(hz)
  if abs(cz) > ez + ahz: return false
  const eps = 9.999999747378752e-05'f32
  if abs(cz * hy - cy * hz) > ey * ahz + eps + ez * ahy: return false
  if abs(hz * cx - cz * hx) > ahz * ex + eps + ez * ahx: return false
  not (abs(cy * hx - cx * hy) > ex * ahy + eps + ey * ahx)

proc intersectSegment(self: AABB, a: Vec3, b: Vec3, outNear: var Vec3, outFar: var Vec3): bool {.impl: "aabb_intersectSegment".} =
  const eps = 9.999999974752427e-07'f32
  var tNear = 0'f32
  var tFar = 1'f32
  let dx = b.x - a.x
  if abs(dx) >= eps:
    let inv = 1'f32 / dx
    var lo = (self.min.x - a.x) * inv
    var hi = (self.max.x - a.x) * inv
    if lo > hi: swap(lo, hi)

    if not (hi >= 0'f32) or lo > 1'f32: return false
    if lo > 0'f32: tNear = lo
    if not (hi >= 1'f32): tFar = hi
  else:
    if a.x > self.max.x or not (a.x >= self.min.x): return false
  let dy = b.y - a.y
  if abs(dy) >= eps:
    let inv = 1'f32 / dy
    var lo = (self.min.y - a.y) * inv
    var hi = (self.max.y - a.y) * inv
    if lo > hi: swap(lo, hi)
    if tNear > hi or lo > tFar: return false
    if not (tNear >= lo): tNear = lo
    if not (hi >= tFar): tFar = hi
  else:
    if a.y > self.max.y or not (a.y >= self.min.y): return false
  let dz = b.z - a.z
  if abs(dz) >= eps:
    let inv = 1'f32 / dz
    var lo = (self.min.z - a.z) * inv
    var hi = (self.max.z - a.z) * inv
    if lo > hi: swap(lo, hi)
    if tNear > hi or lo > tFar: return false
    if not (tNear >= lo): tNear = lo
  else:
    if a.z > self.max.z or not (a.z >= self.min.z): return false
  let px = dx * tNear + a.x
  let py = dy * tNear + a.y
  let pz = dz * tNear + a.z
  outNear = Vec3(x: px, y: py, z: pz)
  if not (abs(px - self.min.x) >= eps) or not (abs(px - self.max.x) >= eps):
    outFar = Vec3(x: (if b.x - a.x > 0'f32: -1'f32 else: 1'f32), y: 0'f32, z: 0'f32)
  elif not (abs(py - self.min.y) >= eps) or not (abs(py - self.max.y) >= eps):
    outFar = Vec3(x: 0'f32, y: (if b.y - a.y > 0'f32: -1'f32 else: 1'f32), z: 0'f32)
  elif not (abs(pz - self.min.z) >= eps) or not (abs(pz - self.max.z) >= eps):
    outFar = Vec3(x: 0'f32, y: 0'f32, z: (if b.z - a.z > 0'f32: -1'f32 else: 1'f32))
  true

proc move(self: var AABB, v: Vec3) {.impl: "aabb_move".} =
  self.min.x = self.min.x + v.x
  self.min.y = self.min.y + v.y
  self.min.z = self.min.z + v.z
  self.max.x = self.max.x + v.x
  self.max.y = self.max.y + v.y
  self.max.z = self.max.z + v.z

proc move(self: var AABB, x: float32, y: float32, z: float32) {.impl: "aabb_moveV2".} =
  self.min.x = x + self.min.x
  self.min.y = y + self.min.y
  self.min.z = z + self.min.z
  self.max.x = x + self.max.x
  self.max.y = y + self.max.y
  self.max.z = z + self.max.z

proc centerAt(self: var AABB, v: Vec3) {.impl: "aabb_centerAt".} =
  let hx = (self.max.x - self.min.x) * 0.5'f32
  let hy = (self.max.y - self.min.y) * 0.5'f32
  let hz = (self.max.z - self.min.z) * 0.5'f32
  self.min = Vec3(x: v.x - hx, y: v.y - hy, z: v.z - hz)
  self.max = Vec3(x: hx + v.x, y: hy + v.y, z: hz + v.z)

proc getBounds(self: AABB): Vec3 {.impl: "aabb_getBounds".} =
  Vec3(x: self.max.x - self.min.x, y: self.max.y - self.min.y, z: self.max.z - self.min.z)

proc resize(self: AABB, size: Vec3): AABB {.impl: "aabb_resize".} =
  let cx = (self.max.x - self.min.x) * 0.5'f32 + self.min.x
  let cy = (self.max.y - self.min.y) * 0.5'f32 + self.min.y
  let cz = (self.max.z - self.min.z) * 0.5'f32 + self.min.z
  box(cx - size.x * 0.5'f32, cy - size.y * 0.5'f32, cz - 0.5'f32 * size.z,
      size.x * 0.5'f32 + cx, size.y * 0.5'f32 + cy, 0.5'f32 * size.z + cz)

proc getCenter(self: AABB): Vec3 {.impl: "aabb_getCenter".} =
  Vec3(x: (self.max.x - self.min.x) * 0.5'f32 + self.min.x,
       y: (self.max.y - self.min.y) * 0.5'f32 + self.min.y,
       z: (self.max.z - self.min.z) * 0.5'f32 + self.min.z)

proc contains(self: AABB, v: Vec3): bool {.impl: "aabb_contains".} =
  v.x > self.min.x and not (v.x >= self.max.x) and
    v.y > self.min.y and not (v.y >= self.max.y) and
    v.z > self.min.z and not (v.z >= self.max.z)

proc contains(self: AABB, other: AABB): bool {.impl: "aabb_containsV2".} =
  self.min.x < other.min.x and not (other.min.x >= self.max.x) and
    self.min.y < other.min.y and not (other.min.y >= self.max.y) and
    self.min.z < other.min.z and not (other.min.z >= self.max.z) and
    not (self.min.x >= other.max.x) and not (other.max.x >= self.max.x) and
    not (self.min.y >= other.max.y) and not (other.max.y >= self.max.y) and
    other.max.z < self.max.z and not (self.min.z >= other.max.z)

proc getSize(self: AABB): float32 {.impl: "aabb_getSize".} =
  (((((self.max.x - self.min.x) + self.max.y) - self.min.y) + self.max.z) - self.min.z) * 0.33333334'f32

proc getVolume(self: AABB): float32 {.impl: "aabb_getVolume".} =
  (self.max.z - self.min.z) * (self.max.x - self.min.x) * (self.max.y - self.min.y)

proc shrink(self: AABB, v: Vec3): AABB {.impl: "aabb_shrink".} =
  let hiX = self.max.x - v.x
  let loX = v.x + self.min.x
  let hiY = self.max.y - v.y
  let loY = v.y + self.min.y
  let midX = (self.min.x + self.max.x) * 0.5'f32
  let hiZ = self.max.z - v.z
  let loZ = v.z + self.min.z
  let midY = (self.max.y + self.min.y) * 0.5'f32
  let midZ = (self.max.z + self.min.z) * 0.5'f32
  box(if hiX < loX: midX else: loX, if hiY < loY: midY else: loY, if hiZ < loZ: midZ else: loZ,
      if not (loX > hiX): hiX else: midX, if not (loY > hiY): hiY else: midY, if not (loZ > hiZ): hiZ else: midZ)

proc clip(self: AABB, a: Vec3, b: Vec3): HitResult {.impl: "aabb_clip".} =
  if self.empty:
    result.construct(b)
    return
  const
    eps = 1.0000000116860974e-07'f32
    faces = [4'i8, 5, 0, 1, 2, 3]
  var pts: array[6, Vec3]
  var ok: array[6, bool]
  let dx = b.x - a.x
  let dy = b.y - a.y
  let dz = b.z - a.z
  template plane(i: int, num, den: float32) =
    let t = num / den

    if 0'f32 <= t and not (t > 1'f32):
      pts[i] = Vec3(x: t * dx + a.x, y: t * dy + a.y, z: t * dz + a.z)
      ok[i] = true
  if eps <= dx * dx:
    plane(0, self.min.x - a.x, dx)
    plane(1, self.max.x - a.x, dx)
  if eps <= dy * dy:
    plane(2, self.min.y - a.y, dy)
    plane(3, self.max.y - a.y, dy)
  if eps <= dz * dz:
    plane(4, self.min.z - a.z, dz)
    plane(5, self.max.z - a.z, dz)
  for i in 0 .. 1:

    if not (pts[i].y >= self.min.y) or self.max.y < pts[i].y or not (pts[i].z >= self.min.z) or self.max.z < pts[i].z:
      ok[i] = false
  for i in 2 .. 3:
    if not (pts[i].x >= self.min.x) or self.max.x < pts[i].x or not (pts[i].z >= self.min.z) or self.max.z < pts[i].z:
      ok[i] = false
  for i in 4 .. 5:
    if not (pts[i].x >= self.min.x) or self.max.x < pts[i].x or not (pts[i].y >= self.min.y) or self.max.y < pts[i].y:
      ok[i] = false
  var best = -1
  for i in 0 .. 5:
    if ok[i] and (best < 0 or not (sqrDist(pts[i], a) >= sqrDist(pts[best], a))):
      best = i
  if best < 0:
    result.construct(b)
  else:
    result.construct(BlockPos(x: 0, y: 0, z: 0), faces[best], pts[best])

proc isEmpty(self: AABB): bool {.impl: "aabb_isEmpty".} =
  self.empty

proc set(self: var AABB, other: AABB) {.impl: "aabb_setV2".} =
  self.min = other.min
  self.max = other.max
  self.empty = isZero(self)

proc set(self: var AABB, x0: float32, y0: float32, z0: float32, x1: float32, y1: float32, z1: float32) {.impl: "aabb_setV3".} =
  self = box(x0, y0, z0, x1, y1, z1)

proc toString(self: AABB): string {.impl: "aabb_toString".} =
  "AABB(" & streamFloat(self.min.x) & "," & streamFloat(self.min.y) & "," & streamFloat(self.min.z) & " to " &
    streamFloat(self.max.x) & "," & streamFloat(self.max.y) & "," & streamFloat(self.max.z) & ")"

proc flooredCopy(self: AABB, minOffset: float32, maxOffset: float32): AABB {.impl: "aabb_flooredCopy".} =
  box(floor(self.min.x + minOffset), floor(self.min.y + minOffset), floor(minOffset + self.min.z),
      floor(self.max.x + maxOffset), floor(self.max.y + maxOffset), floor(maxOffset + self.max.z))

proc flooredCeiledCopy(self: AABB): AABB {.impl: "aabb_flooredCeiledCopy".} =
  box(floor(self.min.x), floor(self.min.y), floor(self.min.z),
      ceil(self.max.x), ceil(self.max.y), ceil(self.max.z))

proc isNan(self: AABB): bool {.impl: "aabb_isNan".} =
  self.min.isNan() or self.max.isNan()

proc `==`(self: AABB, other: AABB): bool {.impl: "aabb_operator".} =
  zfEq(self.min.x, other.min.x) and zfEq(self.min.y, other.min.y) and zfEq(self.min.z, other.min.z) and
    zfEq(self.max.x, other.max.x) and zfEq(self.max.y, other.max.y) and zfEq(self.max.z, other.max.z)
