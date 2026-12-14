import api

proc construct(self: WitherTargetHighestDamage, wither: WitherBoss, targetTypes: seq[MobDescriptor]) {.impl: "withertargethighestdamage_construct".} =
  construct(TargetGoal(self), wither, targetTypes, false, 0, false, 16.0, false)
  self.wither = wither
  self.target = nil
  self.setRequiredControlFlags(1)

proc pickHighest(self: WitherTargetHighestDamage): Entity =
  var best: Entity = nil
  var bestScore = 0'i32
  let party {.cursor.} = self.wither.getPlayerParty()
  for id, score in pairs(party):
    let p = self.wither.getLevel().getPlayer(id)
    if bestScore < score and not p.isNil:
      if self.canAttack(self.wither, p, false, false):
        bestScore = score
        best = p
  best

proc canUse(self: WitherTargetHighestDamage): bool {.impl: "withertargethighestdamage_canUse".} =
  let best = self.pickHighest()
  if best.isNil:
    return false
  if not self.canAttack(self.wither, best, false, false):
    return false
  self.target = best
  true

proc getHighestDamageTarget(self: WitherTargetHighestDamage): Entity {.impl: "withertargethighestdamage_getHighestDamageTarget".} =
  self.pickHighest()

proc canContinueToUse(self: WitherTargetHighestDamage): bool {.impl: "withertargethighestdamage_canContinueToUse".} =
  if not TargetGoal_canContinueToUse(self):
    return false
  self.pickHighest() == self.target

proc start(self: WitherTargetHighestDamage) {.impl: "withertargethighestdamage_start".} =
  self.mob.setTarget(self.target)

proc canAttack(self: WitherTargetHighestDamage, mob: Mob, target: Entity, allowInvulnerable: bool, mustSee: bool): bool {.impl: "withertargethighestdamage_canAttack".} =
  let range = mob.getMutableAttribute(SharedAttributes.FOLLOW_RANGE).getCurrentValue()
  let a = mob.getPos()
  let b = target.getPos()
  if not ((a.z - b.z) * (a.z - b.z) + (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y) > range * range):
    return TargetGoal_canAttack(self, mob, target, allowInvulnerable, mustSee)
  false

proc appendDebugInfo(self: WitherTargetHighestDamage, info: var string) {.impl: "withertargethighestdamage_appendDebugInfo".} =
  info.add " WitherTargetHighestDamage"

proc destruct(self: WitherTargetHighestDamage) {.impl: "withertargethighestdamage_destruct".} =
  self.targetTypes = @[]
  Goal_destruct(self)
