import api
import aitypes
import gamemath

proc construct(self: MoveControl, mob: Mob) {.impl: "movecontrol_construct".} =
  self.mob = mob
  self.wantedPos = mob.pos
  self.speedModifier = 0
  self.wanted = false
  self.maxTurn = 30.0

proc hasWanted(self: MoveControl): bool {.impl: "movecontrol_hasWanted".} =
  self.wanted

proc setWanted(self: MoveControl, wanted: bool) {.impl: "movecontrol_setWanted".} =
  self.wanted = wanted

proc getSpeedModifier(self: MoveControl): float32 {.impl: "movecontrol_getSpeedModifier".} =
  self.speedModifier

proc setSpeedModifier(self: MoveControl, speed: float32) {.impl: "movecontrol_setSpeedModifier".} =
  self.speedModifier = speed

proc getWantedPosition(self: MoveControl): Vec3 {.impl: "movecontrol_getWantedPosition".} =
  self.wantedPos

proc setWantedPosition(self: MoveControl, pos: Vec3, speed: float32) {.impl: "movecontrol_setWantedPosition".} =
  self.wantedPos = pos
  self.speedModifier = speed
  self.wanted = true

proc setMaxTurn(self: MoveControl, maxTurn: float32) {.impl: "movecontrol_setMaxTurn".} =
  self.maxTurn = maxTurn

proc getMaxTurn(self: MoveControl): float32 {.impl: "movecontrol_getMaxTurn".} =
  self.maxTurn

proc tick(self: MoveControl) {.impl: "movecontrol_tick".} =
  if not self.mob.getStatusFlag(EntityFlags(0x2a)):
    self.mob.setYya(0.0'f32)
  if not self.wanted:
    return
  let mob = self.mob
  let dx = self.wantedPos.x - mob.pos.x
  let dy = self.wantedPos.y - mob.aabb.min.y
  let dz = self.wantedPos.z - mob.pos.z
  let dxz = dz * dz + dx * dx
  let d = dy * dy + dxz
  if not mob.getStatusFlag(EntityFlags(0x29)) and not self.mob.getStatusFlag(EntityFlags(0x2a)):
    self.wanted = false
    if not (d >= 0.005'f32):
      return
    let b = self.mob.aabb.getBounds()
    let s = (b.z + b.x) * 0.125'f32
    let r: float32 = if 0.25'f32 < s: 0.25'f32 else: maxss(s, 0.05'f32)
    if r * r < dxz:
      let ang = arctan2(float64(dz), float64(dx))
      let m = self.mob
      let yaw = m.rot.y
      let diff = wrapDegrees((-90.0'f32 - yaw) + float32((ang * 180.0'f64) / float64(aiPi)))
      m.rot.y = clampSym(diff, self.maxTurn) + yaw
    let speed = self.mob.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
    self.mob.setSpeed(self.speedModifier * speed)
    if not (dy > 0.1'f32):
      return
    if maxss(self.mob.width, 1.0'f32) <= dxz:
      return
    if self.mob.getJumpControl().isNil:
      return
    self.mob.getJumpControl().jump()
    return
  let dist = sqrt(d)
  if not (dist >= self.mob.aabb.getSize()):
    self.wanted = false
    let m = self.mob
    m.velocity.x = m.velocity.x * 0.5'f32
    m.velocity.y = m.velocity.y * 0.5'f32
    m.velocity.z = 0.5'f32 * m.velocity.z
  else:
    let m = self.mob
    let k = (1.0'f32 / dist) * self.speedModifier
    m.velocity.x = dx * 0.05'f32 * k + m.velocity.x
    m.velocity.y = (dy * 0.05'f32) * k + m.velocity.y
    m.velocity.z = (dz * 0.05'f32) * k + m.velocity.z
    if self.mob.getTarget().isNil:
      let e = self.mob
      e.rot.y = -(aiRadDeg * float32(arctan2(float64(e.velocity.x), float64(e.velocity.z))))
    else:
      let tx = self.mob.getTarget().getPos().x
      let mx = self.mob.getPos().x
      let tz = self.mob.getTarget().getPos().z
      let mz = self.mob.getPos().z
      self.mob.rot.y = -(aiRadDeg * float32(arctan2(float64(tx - mx), float64(tz - mz))))
    self.mob.yBodyRot = self.mob.rot.y

proc rotlerp(self: MoveControl, a: float32, b: float32, max: float32): float32 {.impl: "movecontrol_rotlerp".} =
  var r = clampSym(wrapDegrees(b - a), max) + a
  if 0.0'f32 <= r:
    if 360.0'f32 < r:
      r = r + -360.0'f32
  else:
    r = r + 360.0'f32
  r

proc initializeFromDefinition(self: MoveControl, desc: MoveControlDescription) {.impl: "movecontrol_initializeFromDefinition".} =
  self.maxTurn = desc.maxTurn

proc destruct(self: MoveControl) {.impl: "movecontrol_destruct".} =
  discard
