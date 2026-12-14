import api
import aitypes

proc construct(self: NearestAttackableTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor], within: float32, a3: int32, mustSee: bool, a5: int32, mustReach: bool, a7: bool) {.impl: "nearestattackabletargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, mustSee, a5, mustReach, within, false)
  self.unk3c = a3
  self.unk41 = a7
  self.setRequiredControlFlags(1)

proc canUse(self: NearestAttackableTargetGoal): bool {.impl: "nearestattackabletargetgoal_canUse".} =
  if self.unk3c > 0:
    if nextIntBound(self.mob.random, self.unk3c) != 0:
      return false
  let t = self.findTarget()
  if not t.isNil:
    self.target = t
  not t.isNil

proc findTarget(self: NearestAttackableTargetGoal): Entity {.impl: "nearestattackabletargetgoal_findTarget".} =
  let mob = self.mob
  for desc in self.targetTypes:
    let maxDist = desc.maxDist
    var list = mob.getRegion().getEntities(mob, mob.aabb.grow(Vec3(x: maxDist, y: maxDist, z: maxDist)))[]
    if list.len != 0:
      sortByDistance(list, mob)
      for e in list:
        if self.canAttack(e, false) and not e.description.typeFamily.isNil:
          if e.hasCategory(EntityCategory(1)):
            if not self.isPlayerTargetVisible(Player(e.get), maxDist):
              continue
            mob.setPersistent()
          return e
  nil

proc canContinueToUse(self: NearestAttackableTargetGoal): bool {.impl: "nearestattackabletargetgoal_canContinueToUse".} =
  if not TargetGoal_canContinueToUse(self):
    return false
  if self.unk41:
    let t = self.findTarget()
    if t != self.target:
      self.target = t
      self.mob.setTarget(t)
  true

proc isPlayerTargetVisible(self: NearestAttackableTargetGoal, player: Player, dist: float32): bool {.impl: "nearestattackabletargetgoal_isPlayerTargetVisible".} =
  let d = player.distanceToSqr(self.mob.getPos())
  var r = dist
  if player.isSneaking():
    r = 0.8'f32 * dist
  if player.isInvisible() and not self.mob.canSeeInvisible():
    let cover = player.getArmorCoverPercentage()
    let m = maxss(0.1'f32, cover)
    r = r * 0.7'f32 * m
  if self.mob.getEntityTypeId() != 0x110b30:
    if player.isHiddenFrom(self.mob):
      r = r * 0.5'f32
  not (d >= r * r) or not (dist >= 0.0'f32)

proc destruct(self: NearestAttackableTargetGoal) {.impl: "nearestattackabletargetgoal_destruct".} =
  self.targetTypes = @[]
  Goal_destruct(self)

proc start(self: NearestAttackableTargetGoal) {.impl: "nearestattackabletargetgoal_start".} =
  self.mob.setTarget(self.target)

proc appendDebugInfo(self: NearestAttackableTargetGoal, info: var string) {.impl: "nearestattackabletargetgoal_appendDebugInfo".} =
  info.add "NearestAttackableTarget"
