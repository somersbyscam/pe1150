import api
import aitypes

proc construct(self: SlimeRandomDirectionGoal, mob: Mob) {.impl: "slimerandomdirectiongoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.unkc = 0
  self.unk10 = 0
  self.setRequiredControlFlags(2)

proc canUse(self: SlimeRandomDirectionGoal): bool {.impl: "slimerandomdirectiongoal_canUse".} =
  if self.mob.getMoveControl().isNil:
    return false
  if not self.mob.getTarget().isNil:
    return false
  if self.mob.onGround:
    return true
  if self.mob.isInWater():
    return true
  self.mob.isInLava()

proc tick(self: SlimeRandomDirectionGoal) {.impl: "slimerandomdirectiongoal_tick".} =
  let t = self.unk10
  self.unk10 = t - 1
  if t < 2:
    self.unk10 = int32(self.mob.random.genrand_int32() mod 0x3c'u32) + 0x28
    self.unkc = float32(self.mob.random.genrand_int32() mod 0x168'u32)
  let mc = self.mob.getMoveControl()
  let yRot = self.mob.rot.y
  let wanted = self.unkc
  let maxTurn = mc.getMaxTurn()
  self.mob.rot.y = clampSym(wrapDegrees(wanted - yRot), maxTurn) + yRot

proc appendDebugInfo(self: SlimeRandomDirectionGoal, info: var string) {.impl: "slimerandomdirectiongoal_appendDebugInfo".} =
  info.add "SlimeRandomDirection"

proc destruct(self: SlimeRandomDirectionGoal) {.impl: "slimerandomdirectiongoal_destruct".} =
  Goal_destruct(self)
