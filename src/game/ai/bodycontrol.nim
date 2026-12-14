import api
import aitypes

proc construct(self: BodyControl, mob: Mob) {.impl: "bodycontrol_construct".} =
  self.mob = mob
  self.unk8 = 0
  self.unkc = 0

proc clientTick(self: BodyControl) {.impl: "bodycontrol_clientTick".} =
  let client = self.mob.getLevel().isClientSide()
  let m = self.mob
  var speedSqr: float32
  if not client:
    speedSqr = m.velocity.z * m.velocity.z + m.velocity.x * m.velocity.x
  else:
    let dx = m.posOld.x - m.pos.x
    let dy = m.posOld.y - m.pos.y
    let dz = m.posOld.z - m.pos.z
    speedSqr = dz * dz + dx * dx + dy * dy
  if speedSqr > MoveControl.MIN_SPEED_SQR:
    let b = m.yBodyRot
    var d = wrapDegrees(m.rot.y - b)
    d = maxss(minss(d, 25.0'f32), -25.0'f32)
    m.yBodyRot = d + b
    self.unkc = self.mob.yHeadRot
    self.unk8 = 0
    return
  let h = m.yHeadRot
  var lim = 75.0'f32
  if not (abs(h - self.unkc) > 15.0'f32):
    let t = self.unk8
    self.unk8 = t + 1
    if t > 9:
      let f = float32(t - 9) * -0.1'f32 + 1.0'f32
      lim = maxss(0.0'f32, f) * 75.0'f32
  else:
    self.unk8 = 0
    self.unkc = h
  let d = wrapDegrees(h - m.yBodyRot)
  let r = minss(maxss(-lim, d), lim)
  m.yBodyRot = h - r

proc destruct(self: BodyControl) {.impl: "bodycontrol_destruct".} =
  discard
