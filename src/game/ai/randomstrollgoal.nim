import api
import aitypes

proc construct(self: RandomStrollGoal, mob: Mob, speed: float32, xzDist: int32, yDist: int32) {.impl: "randomstrollgoal_construct".} =
  construct(Goal(self))
  self.wantedPos = default(Vec3)
  self.mob = mob
  self.speed = speed
  self.xzDist = xzDist
  self.yDist = yDist
  self.setRequiredControlFlags(3)

proc canUse(self: RandomStrollGoal): bool {.impl: "randomstrollgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.mob.getNoActionTime() >= 100:
    return false
  if nextIntBound(self.mob.getLevel().getRandom(), 0x78) != 0:
    return false
  var pos = Vec3(x: 0, y: 0, z: 0)
  if not RandomPos.getPos(pos, self.mob, self.xzDist, self.yDist):
    return false
  self.wantedPos = pos
  true

proc canContinueToUse(self: RandomStrollGoal): bool {.impl: "randomstrollgoal_canContinueToUse".} =
  not self.mob.getNavigation().isDone()

proc start(self: RandomStrollGoal) {.impl: "randomstrollgoal_start".} =
  discard self.mob.getNavigation().moveTo(self.wantedPos, self.speed)

proc appendDebugInfo(self: RandomStrollGoal, info: var string) {.impl: "randomstrollgoal_appendDebugInfo".} =
  info.add "RandomStroll"

proc destruct(self: RandomStrollGoal) {.impl: "randomstrollgoal_destruct".} =
  Goal_destruct(self)
