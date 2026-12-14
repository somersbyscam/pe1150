from gamemath import sqrt
import api

proc getContactPoint(self: RopeAABB, pos: Vec3, radius: float32, contact: var AABBContactPoint): bool {.impl: "ropeaabb_getContactPoint".} =
  const eps = 9.999999747378752e-06'f32
  let box = self.box
  var inside = 0'i32

  var cx: float32
  var dir: int32
  var d = pos.x - box.max.x
  if d > eps:
    cx = box.max.x
    dir = 1
  else:
    let e = box.min.x - pos.x
    if e > eps:
      cx = box.min.x
      dir = -1
      d = e
    else:
      dir = if d > e: 1 else: -1
      d = if d > e: d else: e
      inside = 1
      cx = pos.x
  var axis: int32
  var best: float32
  if d > -3.4028234663852886e+38'f32:
    axis = 0
    if d > radius:
      return false
    best = -d
  else:
    dir = 0
    best = 3.4028234663852886e+38'f32
    axis = -1

  var cy: float32
  var dirY: int32
  var dy = pos.y - box.max.y
  if dy > eps:
    cy = box.max.y
    dirY = 1
  else:
    let e = box.min.y - pos.y
    if e > eps:
      cy = box.min.y
      dirY = -1
      dy = e
    else:
      inside = inside + 1
      dirY = if dy > e: 1 else: -1
      dy = if e > dy: e else: dy
      cy = pos.y
  if not ((-0.009999999776482582'f32 - dy) >= best):
    if dy > radius:
      return false
    axis = 1
    best = -dy
    dir = dirY

  var cz: float32
  var dirZ: int32
  var dz = pos.z - box.max.z
  if dz > eps:
    cz = box.max.z
    dirZ = 1
  else:
    let e = box.min.z - pos.z
    if e > eps:
      cz = box.min.z
      dirZ = -1
      dz = e
    else:
      inside = inside + 1
      dirZ = if dz > e: 1 else: -1
      dz = if e > dz: e else: dz
      cz = pos.z
  if best > -dz:
    if dz > radius:
      return false
    axis = 2
    best = -dz
    dir = dirZ
  if (inside and not 1'i32) == 2:
    contact.axis = axis
    let f = float32(dir)
    let depth = (best + radius) * f
    contact.depth = depth
    return depth * f > 0'f32
  contact.axis = -1
  let ox = pos.x - cx
  let oy = pos.y - cy
  let oz = pos.z - cz
  let len = sqrt((oz * oz + ox * ox) + oy * oy)
  let inv = 1'f32 / len
  contact.normal.x = ox * inv
  contact.normal.y = oy * inv
  contact.normal.z = inv * oz
  contact.depth = radius - len
  not ((len - radius) >= -0.0'f32)
