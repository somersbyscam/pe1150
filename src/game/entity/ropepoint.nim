import api

proc getInterpolated(self: RopePoint, alpha: float32): Vec3 {.impl: "ropepoint_getInterpolated".} =
  Vec3(x: self.delta.x * alpha + self.pos.x, y: self.delta.y * alpha + self.pos.y, z: alpha * self.delta.z + self.pos.z)

proc update(self: var RopePoint, pos: Vec3) {.impl: "ropepoint_update".} =
  let ox = self.pos.x
  let oy = self.pos.y
  let oz = self.pos.z
  self.pos.x = ox + self.delta.x
  self.pos.y = oy + self.delta.y
  self.pos.z = oz + self.delta.z
  self.delta.x = pos.x - (ox + self.delta.x)
  self.delta.y = pos.y - (oy + self.delta.y)
  self.delta.z = pos.z - (oz + self.delta.z)

proc construct(self: var RopePoint, pos: Vec3) {.impl: "ropepoint_construct".} =
  self.pos = pos
  self.delta = default(Vec3)
