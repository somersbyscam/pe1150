import api
import aitypes
import gamemath

proc construct(self: RandomLookAroundGoal, mob: Mob, a1: int32, a2: int32) {.impl: "randomlookaroundgoal_construct".} =
  construct(Goal(self))
  self.unk8 = 0
  self.unkc = 0
  self.lookTime = 0
  self.mob = mob
  self.setRequiredControlFlags(3)

proc canUse(self: RandomLookAroundGoal): bool {.impl: "randomlookaroundgoal_canUse".} =
  not (nextFloat01(self.mob.getLevel().getRandom()) >= 0.02'f32)

proc canContinueToUse(self: RandomLookAroundGoal): bool {.impl: "randomlookaroundgoal_canContinueToUse".} =
  self.lookTime >= 0

proc start(self: RandomLookAroundGoal) {.impl: "randomlookaroundgoal_start".} =
  var f = nextFloat01(self.mob.getLevel().getRandom())
  f = (f + f) * aiPi
  self.unk8 = cos(f)
  self.unkc = sin(f)
  self.lookTime = nextIntBound(self.mob.getLevel().getRandom(), 0x14) + 0x14

proc tick(self: RandomLookAroundGoal) {.impl: "randomlookaroundgoal_tick".} =
  dec self.lookTime
  let look = self.mob.getLookControl()
  let dx = self.unk8
  let x = self.mob.pos.x
  let y = self.mob.pos.y
  let wy = y + self.mob.getHeadHeight()
  let wz = self.unkc + self.mob.pos.z
  let wanted = Vec3(x: dx + x, y: wy, z: wz)
  look.setLookAt(wanted, 10.0'f32, self.mob.getMaxHeadXRot())

proc appendDebugInfo(self: RandomLookAroundGoal, info: var string) {.impl: "randomlookaroundgoal_appendDebugInfo".} =
  info.add "RandomLookAround"

proc destruct(self: RandomLookAroundGoal) {.impl: "randomlookaroundgoal_destruct".} =
  Goal_destruct(self)
