import api
import aitypes

proc appendDebugInfo(self: TargetGoal, info: var string) {.impl: "targetgoal_appendDebugInfo".} =
  info.add "Target"

proc isTargetGoal(self: TargetGoal): bool {.impl: "targetgoal_isTargetGoal".} =
  true

proc destruct(self: TargetGoal) {.impl: "targetgoal_destruct".} =
  self.targetTypes = @[]
  Goal_destruct(self)

proc construct(self: TargetGoal, mob: Mob, targetTypes: seq[MobDescriptor], mustSee: bool, a3: int32, mustReach: bool, within: float32, a6: bool) {.impl: "targetgoal_construct".} =
  construct(Goal(self))
  self.targetTypes = targetTypes
  self.within = within
  self.mustSee = mustSee
  self.unk1c = a3
  self.mustReach = mustReach
  self.unk24 = 0
  self.unk28 = 0
  self.unk2c = 0
  self.unk30 = a6
  self.mob = mob

proc canContinueToUse(self: TargetGoal): bool {.impl: "targetgoal_canContinueToUse".} =
  let target = self.mob.getTarget()
  if target.isNil:
    return false
  if not target.isAlive():
    return false
  if not self.unk30:
    let mine = self.mob.getPlayerOwner()
    if mine == target.getPlayerOwner() and not target.getPlayerOwner().isNil:
      return false
  let attr = self.mob.getMutableAttribute(SharedAttributes.FOLLOW_RANGE)
  let dist: float32 = if attr.isNil: self.within else: attr.getCurrentValue()
  if self.mob.distanceToSqr(target) > dist * dist:
    return false
  if self.mustSee:
    if self.mob.getSensing()[].canSee(target):
      self.unk2c = 0
    else:
      let t = self.unk2c
      self.unk2c = t + 1
      if t >= self.unk1c:
        self.mob.setTarget(nil)
        return false
  if target.hasCategory(EntityCategory(1)):
    if Player(target).abilities.getBool(Abilities.INVULNERABLE):
      return false
  true

proc getFollowDistance(self: TargetGoal): float32 {.impl: "targetgoal_getFollowDistance".} =
  let attr = self.mob.getMutableAttribute(SharedAttributes.FOLLOW_RANGE)
  if attr.isNil: self.within
  else: attr.getCurrentValue()

proc start(self: TargetGoal) {.impl: "targetgoal_start".} =
  self.unk24 = 0
  self.unk28 = 0
  self.unk2c = 0

proc stop(self: TargetGoal) {.impl: "targetgoal_stop".} =
  self.mob.setTarget(nil)

proc canAttack(self: TargetGoal, mob: Mob, target: Entity, allowInvulnerable: bool, mustSee: bool): bool {.impl: "targetgoal_canAttack".} =
  if target == nil or Entity(mob) == target or not target.isAlive() or target.description == nil:
    return false
  let owner = mob.getLevel().fetchEntity(mob.getOwnerId(), false)
  if owner == target and owner != nil and not self.unk30:
    return false
  if self.targetTypes.len != 0:
    var matched = false
    for desc in self.targetTypes:
      var params: VariantParameterList
      mob.initParams(params)
      params.setParameter("other", target)
      if desc.filter.evaluate(mob, params):
        matched = true
    if not matched:
      return false
  if not mob.canAttack(target, allowInvulnerable):
    return false
  block invulnerable:
    if not self.unk30 and mob.getSourceUniqueID().id != -1:
      if mob.getSourceUniqueID().id == target.getSourceUniqueID().id:
        return false
      if self.mob.getSourceUniqueID().id == target.getSourceUniqueID().id:
        return false

      break invulnerable
    let isPlayer = target.hasCategory(EntityCategory(1))
    if not allowInvulnerable and isPlayer:
      if cast[Player](target).abilities.getBool(Abilities.INVULNERABLE):
        return false
      if int32(self.mob.getLevel().getDifficulty()) == 0:
        return false
  if mustSee and not self.mob.getSensing()[].canSee(target):
    return false
  true

proc canAttack(self: TargetGoal, target: Entity, allowInvulnerable: bool): bool {.impl: "targetgoal_canAttackV2".} =
  if not self.canAttack(self.mob, target, allowInvulnerable, self.mustSee):
    return false
  if not self.mob.isWithinRestriction(initBlockPos(target.pos.x, target.pos.y, target.pos.z)):
    return false
  if self.mustReach:
    let t = self.unk28
    self.unk28 = t - 1
    if t <= 1:
      self.unk24 = 0
    if self.unk24 == 0:
      self.unk24 = if self.canReach(target): 1 else: 2
    if self.unk24 == 2:
      return false
  true

proc canReach(self: TargetGoal, target: Entity): bool {.impl: "targetgoal_canReach".} =
  if self.mob.getNavigation().isNil:
    return false
  self.unk28 = nextIntBound(self.mob.random, 5) + 10
  let path = self.mob.getNavigation().createPath(target)
  if path.isNil:
    return false
  let last = path.last()
  if last == nil:
    return false
  let dx = last.pos.x - ifloor(target.pos.x)
  let dz = last.pos.z - ifloor(target.pos.z)
  cast[uint32](dz *% dz +% dx *% dx) < 3'u32
