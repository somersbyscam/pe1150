import gamemath
import api
import aitypes

proc construct(self: VexMoveControl, mob: Mob) {.impl: "vexmovecontrol_construct".} =
  construct(MoveControl(self), mob)

proc tick(self: VexMoveControl) {.impl: "vexmovecontrol_tick".} =
  if not self.hasWanted():
    return
  var mob = self.mob
  let dx = self.wantedPos.x - mob.pos.x
  let dy = self.wantedPos.y - mob.pos.y
  let dz = self.wantedPos.z - mob.pos.z
  let len = sqrt(dz * dz + dx * dx + dy * dy)
  if not (len >= mob.aabb.getSize()):
    self.wanted = false
    mob = self.mob
    mob.velocity.x = mob.velocity.x * 0.5'f32
    mob.velocity.y = mob.velocity.y * 0.5'f32
    mob.velocity.z = 0.5'f32 * mob.velocity.z
    return
  let k = (1.0'f64 / float64(len)) * 0.05'f64
  var step = float64(dx) * k
  mob.velocity.x = float32(float64(mob.velocity.x) + step * float64(self.getSpeedModifier()))
  step = float64(dy) * k
  mob.velocity.y = float32(float64(mob.velocity.y) + step * float64(self.getSpeedModifier()))
  step = float64(dz) * k
  mob.velocity.z = float32(float64(mob.velocity.z) + step * float64(self.getSpeedModifier()))
  if self.mob.getTarget().isNil:
    mob = self.mob
    mob.rot.y = -(aiRadDeg * float32(arctan2(float64(mob.velocity.x), float64(mob.velocity.z))))
  else:
    let tx = self.mob.getTarget().getPos().x
    let mx = self.mob.getPos().x
    let tz = self.mob.getTarget().getPos().z
    let mz = self.mob.getPos().z
    self.mob.rot.y = -(aiRadDeg * float32(arctan2(float64(tx - mx), float64(tz - mz))))
  self.mob.yBodyRot = self.mob.rot.y

proc destruct(self: VexMoveControl) {.impl: "vexmovecontrol_destruct".} =
  discard
