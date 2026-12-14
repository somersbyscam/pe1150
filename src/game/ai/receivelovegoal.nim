import api

proc construct(self: ReceiveLoveGoal, villager: Villager) {.impl: "receivelovegoal_construct".} =
  construct(Goal(self))
  self.villager = villager
  self.setRequiredControlFlags(7)

proc canUse(self: ReceiveLoveGoal): bool {.impl: "receivelovegoal_canUse".} =
  self.villager.isInLove()

proc canContinueToUse(self: ReceiveLoveGoal): bool {.impl: "receivelovegoal_canContinueToUse".} =
  self.villager.isInLove()

proc tick(self: ReceiveLoveGoal) {.impl: "receivelovegoal_tick".} =
  let partner = self.villager.getLevel().fetchEntity(self.villager.lovePartnerId(), false)
  if partner.isNil:
    return
  if partner.getEntityTypeId() != 0x30f:
    return
  self.villager.getLookControl().setLookAt(partner, 10.0'f32, 30.0'f32)
  if 9.0'f32 < self.villager.distanceToSqr(partner):
    discard self.villager.getNavigation().moveTo(partner, 0.25'f32)
  if self.villager.random.genrand_int32() mod 0x23'u32 == 0:
    self.villager.getRegion().getLevel2().broadcastEntityEvent(self.villager, EntityEvent(0x15), 0)

proc appendDebugInfo(self: ReceiveLoveGoal, info: var string) {.impl: "receivelovegoal_appendDebugInfo".} =
  info.add "ReceiveLove"

proc destruct(self: ReceiveLoveGoal) {.impl: "receivelovegoal_destruct".} =
  Goal_destruct(self)
