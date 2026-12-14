import api

proc construct(self: DefendVillageTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor]) {.impl: "defendvillagetargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, false, 1, false, 16.0, false)
  self.village.reset()
  self.unk40 = nil
  self.setRequiredControlFlags(1)

proc updateNearestVillager(self: DefendVillageTargetGoal): bool {.impl: "defendvillagetargetgoal_updateNearestVillager".} =
  if not self.village.expired:
    let v = self.village.lock()
    let c = v.getCenter()
    let p = initBlockPos(self.mob.getPos())
    let r = Villages.MAX_DOOR_DIST
    let dz = float32(p.z - c.z)
    let dx = float32(p.x - c.x)
    let dy = float32(p.y - c.y)
    if not (dz * dz + dx * dx + dy * dy > float32(r * r)):
      return true
  let found = self.mob.getLevel().getVillages().fetchClosestVillage2D(initBlockPos(self.mob.getPos()),
    Villages.MAX_DOOR_DIST)
  if found.isNil:
    self.village.reset()
    return false
  self.village = found.weak()
  not self.village.expired

proc canUse(self: DefendVillageTargetGoal): bool {.impl: "defendvillagetargetgoal_canUse".} =
  if self.village.expired:
    discard self.updateNearestVillager()
    return false
  let v = self.village.lock()
  self.unk40 = v.getClosestAggressor(self.mob)
  if self.canAttack(self.unk40, false):
    return true
  if self.mob.random.genrand_int32() mod 20'u32 != 0:
    return false
  self.unk40 = v.getClosestBadStandingPlayer(self.mob)
  self.canAttack(self.unk40, false)

proc start(self: DefendVillageTargetGoal) {.impl: "defendvillagetargetgoal_start".} =
  self.mob.setTarget(self.unk40)
  TargetGoal_start(self)

proc appendDebugInfo(self: DefendVillageTargetGoal, info: var string) {.impl: "defendvillagetargetgoal_appendDebugInfo".} =
  info.add "DefendVillageTarget"

proc destruct(self: DefendVillageTargetGoal) {.impl: "defendvillagetargetgoal_destruct".} =
  self.village.reset()
  self.targetTypes = @[]
  Goal_destruct(self)
