import api

proc construct(self: var MovementInterpolator) {.impl: "movementinterpolator_construct".} =
  self.pos = default(Vec3)
  self.rot = default(Vec2)
  self.steps = 0

proc lerpTo(self: var MovementInterpolator, pos: Vec3, rot: Vec2, steps: int32) {.impl: "movementinterpolator_lerpTo".} =
  self.pos = pos
  self.rot = rot
  self.steps = steps

import gamemath

proc wrapDegrees(delta: float32): float32 =
  var v = if delta < 180.0'f32: delta else: delta + -360.0'f32
  if v < -180.0'f32:
    v = v + 360.0'f32
  v

proc tick(self: var MovementInterpolator, entity: Entity) {.impl: "movementinterpolator_tick".} =
  if self.steps <= 0:
    return
  let oldY = entity.getPos().y
  var rot: Vec2
  if self.steps == 1:
    entity.setPos(self.pos)
    rot = self.rot
  else:
    let t = 1.0'f32 / float32(self.steps)
    let cur = entity.getPos()
    entity.setPos(Vec3(x: (self.pos.x - cur.x) * t + cur.x, y: (self.pos.y - cur.y) * t + cur.y,
      z: (self.pos.z - cur.z) * t + cur.z))
    let now = entity.getRotation()
    rot.x = wrapDegrees(math.mod(self.rot.x - now.x, 360.0'f32)) * t + now.x
    rot.y = wrapDegrees(math.mod(self.rot.y - now.y, 360.0'f32)) * t + now.y
  entity.setRot(rot)
  let drop = oldY - entity.getPos().y
  entity.fallDistance = maxss(0.0'f32, drop) + entity.fallDistance
  self.steps = self.steps - 1

proc stop(self: var MovementInterpolator) {.impl: "movementinterpolator_stop".} =
  self.steps = 0
