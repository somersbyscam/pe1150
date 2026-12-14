import api
import game/entity/entitytypes

proc construct(self: LookAtTradingPlayerGoal, mob: Mob, filter: DefinitionFilter, lookDistance: float32, probability: float32, minLookTime: int32, maxLookTime: int32, angleOfViewX: int32, angleOfViewY: int32) {.impl: "lookattradingplayergoal_construct".} =
  construct(LookAtEntityGoal(self), mob, filter, lookDistance, probability, minLookTime, maxLookTime, angleOfViewX, angleOfViewY)
  self.trader = mob

proc destruct(self: LookAtTradingPlayerGoal) {.impl: "lookattradingplayergoal_destruct".} =
  LookAtEntityGoal_destruct(self)

proc canUse(self: LookAtTradingPlayerGoal): bool {.impl: "lookattradingplayergoal_canUse".} =
  let p = self.trader.getTradingPlayer()
  if not p.isNil and p.isAlive():
    self.lookAt.set(p)

  false

proc appendDebugInfo(self: LookAtTradingPlayerGoal, info: var string) {.impl: "lookattradingplayergoal_appendDebugInfo".} =
  info.add "LookAtTradingPlayer"

proc canContinueToUse(self: LookAtTradingPlayerGoal): bool {.impl: "lookattradingplayergoal_canContinueToUse".} =
  let e = self.lookAt.lock()
  if e.isNil or not e.isAlive():
    return false
  let p = self.trader.getTradingPlayer()
  if p.isNil:
    return false
  p.isAlive()
