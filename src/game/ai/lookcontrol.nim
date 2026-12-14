import api
import aitypes
import gamemath

proc construct(self: LookControl, mob: Mob) {.impl: "lookcontrol_construct".} =
  self.mob = mob
  self.yMax = 0
  self.xMax = 0
  self.hasWanted = false
  self.wantedPos = default(Vec3)

proc setLookAt(self: LookControl, entity: Entity, yMax: float32, xMax: float32) {.impl: "lookcontrol_setLookAt".} =
  if entity.isNil:
    return
  self.wantedPos.x = entity.pos.x
  if not entity.hasCategory(EntityCategory(2)):
    self.wantedPos.y = (entity.aabb.max.y + entity.aabb.min.y) * 0.5'f32
  else:
    let y = entity.pos.y
    self.wantedPos.y = y + entity.getHeadHeight()
  self.wantedPos.z = entity.pos.z
  self.yMax = yMax
  self.xMax = xMax
  self.hasWanted = true

proc setLookAt(self: LookControl, pos: Vec3, yMax: float32, xMax: float32) {.impl: "lookcontrol_setLookAtV2".} =
  self.wantedPos = pos
  self.yMax = yMax
  self.xMax = xMax
  self.hasWanted = true

proc tick(self: LookControl) {.impl: "lookcontrol_tick".} =
  self.mob.rot.x = 0
  if not self.hasWanted:
    let m = self.mob
    let h = m.yHeadRot
    var d = wrapDegrees(m.yBodyRot - h)
    d = minss(d, 10.0'f32)
    d = maxss(d, -10.0'f32)
    m.yHeadRot = d + h
  else:
    self.hasWanted = false
    var m = self.mob
    let dx = self.wantedPos.x - m.pos.x
    let wy = self.wantedPos.y
    let my = m.pos.y
    let hh = m.getHeadHeight()
    m = self.mob
    let dz = self.wantedPos.z - m.pos.z
    let a1 = arctan2(float64(dz), float64(dx))
    let k = 1.0'f64 / float64(aiPi)
    let yawT = float32(a1 * 180.0'f64 * k) + -90.0'f32
    let a2 = arctan2(float64((wy - my) - hh), float64(sqrt(dz * dz + dx * dx)))
    let pitch = m.rot.x
    let dp = wrapDegrees((-pitch) - float32(180.0'f64 * a2 * k))
    m.rot.x = clampSym(dp, self.xMax) + pitch
    m = self.mob
    let h = m.yHeadRot
    let dyaw = wrapDegrees(yawT - h)
    m.yHeadRot = clampSym(dyaw, self.yMax) + h
  let mob = self.mob
  var diff = mob.yHeadRot - mob.yBodyRot
  while not (diff >= -180.0'f32):
    diff = diff + 360.0'f32
  while 180.0'f32 <= diff:
    diff = diff + -360.0'f32
  if not mob.getNavigation().isNil:
    if not self.mob.getNavigation().isDone():
      if not (diff >= -75.0'f32):
        self.mob.yHeadRot = self.mob.yBodyRot + -75.0'f32
      if 75.0'f32 < diff:
        self.mob.yHeadRot = self.mob.yBodyRot + 75.0'f32

proc getWantedPos(self: LookControl): Vec3 {.impl: "lookcontrol_getWantedPos".} =
  self.wantedPos

proc getHasWanted(self: LookControl): bool {.impl: "lookcontrol_getHasWanted".} =
  self.hasWanted

proc destruct(self: LookControl) {.impl: "lookcontrol_destruct".} =
  discard
