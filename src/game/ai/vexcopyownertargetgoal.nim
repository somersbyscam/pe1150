import api

proc construct(self: VexCopyOwnerTargetGoal, mob: Mob, targetTypes: seq[MobDescriptor]) {.impl: "vexcopyownertargetgoal_construct".} =
  construct(TargetGoal(self), mob, targetTypes, false, 0, false, 16.0, false)

proc canUse(self: VexCopyOwnerTargetGoal): bool {.impl: "vexcopyownertargetgoal_canUse".} =
  if self.mob.getOwner().isNil:
    return false
  if self.mob.getOwner().getTarget().isNil:
    return false
  self.mob.canAttack(self.mob.getOwner().getTarget(), false)

proc start(self: VexCopyOwnerTargetGoal) {.impl: "vexcopyownertargetgoal_start".} =
  self.mob.setTarget(self.mob.getOwner().getTarget())

proc appendDebugInfo(self: VexCopyOwnerTargetGoal, info: var string) {.impl: "vexcopyownertargetgoal_appendDebugInfo".} =
  info.add " VexCopyOwnerTargetGoal"

proc destruct(self: VexCopyOwnerTargetGoal) {.impl: "vexcopyownertargetgoal_destruct".} =
  self.targetTypes = @[]
  Goal_destruct(self)
