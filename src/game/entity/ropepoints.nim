import api

proc size(self: RopePoints): uint32 {.impl: "ropepoints_size".} =
  self.count

proc beginRope(self: var RopePoints) {.impl: "ropepoints_beginRope".} =
  self.count = 0

proc endRope(self: var RopePoints) {.impl: "ropepoints_endRope".} =
  self.points.setLen(int(self.count))

proc pushBack(self: var RopePoints, pos: Vec3) {.impl: "ropepoints_pushBack".} =
  if int(self.count) == self.points.len:

    self.points.add RopePoint(pos: pos, delta: Vec3())
  else:
    let i = int(self.count)
    self.count += 1
    let x = self.points[i].pos.x + self.points[i].delta.x
    self.points[i].pos.x = x
    let y = self.points[i].pos.y + self.points[i].delta.y
    self.points[i].pos.y = y
    let z = self.points[i].pos.z + self.points[i].delta.z
    self.points[i].pos.z = z
    self.points[i].delta.x = pos.x - x
    self.points[i].delta.y = pos.y - y
    self.points[i].delta.z = pos.z - z

proc getInterpolated(self: RopePoints, index: uint32, alpha: float32): Vec3 {.impl: "ropepoints_getInterpolated".} =
  let pt = self.points[int(index)]
  Vec3(x: pt.delta.x * alpha + pt.pos.x, y: pt.delta.y * alpha + pt.pos.y, z: alpha * pt.delta.z + pt.pos.z)

proc reserve(self: var RopePoints, count: uint32) {.impl: "ropepoints_reserve".} =
  discard

proc freezeInterpolation(self: var RopePoints) {.impl: "ropepoints_freezeInterpolation".} =
  for i in 0 ..< int(self.count):
    self.points[i].pos.x = self.points[i].pos.x + self.points[i].delta.x
    self.points[i].pos.y = self.points[i].pos.y + self.points[i].delta.y
    self.points[i].pos.z = self.points[i].pos.z + self.points[i].delta.z
    self.points[i].delta = Vec3()
