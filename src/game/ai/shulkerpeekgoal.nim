import api
import game/entity/entitydatautil

proc construct(self: ShulkerPeekGoal, mob: Mob) {.impl: "shulkerpeekgoal_construct".} =
  construct(Goal(self))
  self.mob = mob

proc canUse(self: ShulkerPeekGoal): bool {.impl: "shulkerpeekgoal_canUse".} =
  if not self.mob.getTarget().isNil:
    return false
  self.mob.random.genrand_int32() mod 40'u32 == 0

proc canContinueToUse(self: ShulkerPeekGoal): bool {.impl: "shulkerpeekgoal_canContinueToUse".} =
  if not self.mob.getTarget().isNil:
    return false
  0 < self.peekTime

proc start(self: ShulkerPeekGoal) {.impl: "shulkerpeekgoal_start".} =
  self.peekTime = int32(self.mob.random.genrand_int32() mod 3'u32) * 20 + 20
  self.mob.entityData.setInt(0x40, 60)

proc stop(self: ShulkerPeekGoal) {.impl: "shulkerpeekgoal_stop".} =
  if self.mob.getTarget().isNil:
    self.mob.entityData.setInt(0x40, 0)

proc tick(self: ShulkerPeekGoal) {.impl: "shulkerpeekgoal_tick".} =
  dec self.peekTime

proc appendDebugInfo(self: ShulkerPeekGoal, info: var string) {.impl: "shulkerpeekgoal_appendDebugInfo".} =
  info.add "ShulkerPeek"

proc destruct(self: ShulkerPeekGoal) {.impl: "shulkerpeekgoal_destruct".} =
  Goal_destruct(self)
