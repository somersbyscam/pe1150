import api

proc construct(self: TradeWithPlayerGoal, mob: Mob) {.impl: "tradewithplayergoal_construct".} =
  construct(Goal(self))
  self.mob = mob
  self.setRequiredControlFlags(5)

proc destruct(self: TradeWithPlayerGoal) {.impl: "tradewithplayergoal_destruct".} =
  Goal_destruct(self)

proc canUse(self: TradeWithPlayerGoal): bool {.impl: "tradewithplayergoal_canUse".} =
  let mob = self.mob
  if mob.getNavigation().isNil:
    return false
  if mob.getTradingPlayer().isNil:
    return false
  if not mob.isAlive():
    return false
  if mob.isInWater():
    return false
  if not mob.onGround:
    return false
  mob.getLastHurtByMob().isNil

proc canContinueToUse(self: TradeWithPlayerGoal): bool {.impl: "tradewithplayergoal_canContinueToUse".} =
  if not self.canUse():
    return false
  let p = self.mob.getTradingPlayer()
  if p.isNil:
    return false
  not (self.mob.distanceToSqr(p) > 64.0'f32)

proc start(self: TradeWithPlayerGoal) {.impl: "tradewithplayergoal_start".} =
  self.mob.getNavigation().stop()

proc stop(self: TradeWithPlayerGoal) {.impl: "tradewithplayergoal_stop".} =
  self.mob.setTradingPlayer(nil)

proc appendDebugInfo(self: TradeWithPlayerGoal, info: var string) {.impl: "tradewithplayergoal_appendDebugInfo".} =
  info.add "TradeWithPlayer"
