import api
import aitypes

proc construct(self: SlimeMoveControl, mob: Mob) {.impl: "slimemovecontrol_construct".} =
  construct(MoveControl(self), mob)
  self.unk20 = 0

proc tick(self: SlimeMoveControl) {.impl: "slimemovecontrol_tick".} =
  if self.mob.getJumpControl().isNil:
    return
  self.mob.yHeadRot = self.mob.rot.y
  self.mob.yBodyRot = self.mob.rot.y
  if not self.wanted:
    self.mob.setYya(0.0'f32)
    return
  self.wanted = false
  let mob = self.mob
  let onGround = mob.onGround
  let m = self.speedModifier
  mob.setSpeed(m * mob.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue())
  if onGround:
    let t = self.unk20
    self.unk20 = t - 1
    if t < 1:
      self.unk20 = ftrunc(self.mob.description.movementJump.jumpDelay.getValue(self.mob.random) * 20.0'f32)
      self.mob.getJumpControl().jump()
    else:
      self.mob.setSpeed(0.0'f32)

proc getJumpDelay(self: SlimeMoveControl): int32 {.impl: "slimemovecontrol_getJumpDelay".} =
  ftrunc(self.mob.description.movementJump.jumpDelay.getValue(self.mob.random) * 20.0'f32)

proc destruct(self: SlimeMoveControl) {.impl: "slimemovecontrol_destruct".} =
  discard
