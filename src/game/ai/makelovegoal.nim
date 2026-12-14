import api
import aitypes

proc construct(self: MakeLoveGoal, villager: Villager) {.impl: "makelovegoal_construct".} =
  construct(Goal(self))
  self.villager = villager
  self.loveMakingTime = 0
  self.village.reset()
  self.setRequiredControlFlags(3)

proc partnerOf(self: MakeLoveGoal): Entity {.raises: [].} =
  self.villager.getLevel().fetchEntity(self.villager.lovePartnerId(), false)

proc canUse(self: MakeLoveGoal): bool {.impl: "makelovegoal_canUse".} =
  let mob = self.villager
  if mob.getNavigation().isNil:
    return false
  if mob.isInLove() and not mob.isChasing():
    return false
  if mob.isBaby():
    return false
  if mob.random.genrand_int32() mod 500'u32 != 0:
    return false
  self.village = mob.village
  let village = self.village.lock()
  if village.isNil:
    return false
  if not village.checkNeedMoreVillagers():
    return false
  let list = mob.getRegion().getEntities(EntityType(0x30f), mob.aabb.grow(Vec3(x: 8.0'f32, y: 3.0'f32, z: 8.0'f32)), mob)
  let nav = mob.getNavigation()
  var found: Entity = nil
  var best = cast[float32](0x7f7fffff'u32)
  for e in list[]:
    let partner = e.lovePartnerId()
    if partner.id == -1:
      let d = e.distanceToSqr(Entity(mob))
      if not (d > best) and e.getAge() == 0 and Villager(e.get).isWillingToBreed(true) and
          nav.moveTo(e, 0.6'f32) and not nav.getPath().isNil:
        if nav.getPath().endsInXZ(e.getPos()):
          best = d
          found = e
    else:
      if partner.id == mob.getUniqueID().id:
        found = e
        break
  if found.isNil:
    return false
  mob.setInLove(found)
  mob.setChasing(true)
  found.setInLove(mob)
  Villager(found).setChasing(false)
  Villager(found).stopGoals()
  true

proc start(self: MakeLoveGoal) {.impl: "makelovegoal_start".} =
  self.loveMakingTime = 300

proc stop(self: MakeLoveGoal) {.impl: "makelovegoal_stop".} =
  self.village.reset()
  let partner = self.partnerOf()
  if not partner.isNil:
    partner.setInLove(nil)
  self.villager.setInLove(nil)

proc canContinueToUse(self: MakeLoveGoal): bool {.impl: "makelovegoal_canContinueToUse".} =
  if self.loveMakingTime < 0:
    return false
  if not self.villager.isInLove():
    return false
  let village = self.village.lock()
  if village.isNil or not village.checkNeedMoreVillagers():
    return false
  let partner = self.partnerOf()
  if partner.isNil:
    return false
  if partner.getEntityTypeId() != 0x30f:
    return false
  if not Villager(partner).isWillingToBreed(true):
    return false
  if not (self.villager.distanceToSqr(partner) > 2.25'f32):
    return true
  let nav = self.villager.getNavigation()
  let path = nav.getPath()
  if not path.isNil and path.endsInXZ(partner.getPos()):
    return true
  if not nav.moveTo(partner, 0.6'f32):
    return false
  let p2 = nav.getPath()
  if p2.isNil:
    return false
  p2.endsInXZ(partner.getPos())

proc tick(self: MakeLoveGoal) {.impl: "makelovegoal_tick".} =
  dec self.loveMakingTime
  let partner = self.partnerOf()
  if partner.isNil:
    return
  if partner.getEntityTypeId() != 0x30f:
    return
  self.villager.getLookControl().setLookAt(partner, 10.0'f32, 30.0'f32)
  if self.loveMakingTime == 0:
    if partner.isInLove():
      if not (self.villager.distanceToSqr(partner) > 2.25'f32):
        self.breed(Villager(partner))
  if self.villager.random.genrand_int32() mod 35'u32 == 0:
    self.villager.getRegion().getLevel2().broadcastEntityEvent(self.villager, EntityEvent(0x15), 0)

proc breed(self: MakeLoveGoal, partner: Villager) {.impl: "makelovegoal_breed".} =
  let id = initEntityDefinitionIdentifier(EntityType(self.villager.getEntityTypeId()))
  let born = EntityFactory.createBornEntity(id, self.villager)
  if born.isNil:
    return
  born.initParams.setVillagerParameter("parent", partner)
  born.setPersistent()
  discard self.villager.getLevel().addEntity(self.villager.getRegion(), born)
  if not self.villager.isWillingToBreed(false):
    self.villager.consumeLoveFood()
  self.villager.setWillingToBreed(false)
  if not partner.isWillingToBreed(false):
    partner.consumeLoveFood()
  partner.setWillingToBreed(false)

proc appendDebugInfo(self: MakeLoveGoal, info: var string) {.impl: "makelovegoal_appendDebugInfo".} =
  info.add Util.format("MakeLove[%d]", [fmtArg(self.loveMakingTime)])
  discard self.partnerOf()

proc destruct(self: MakeLoveGoal) {.impl: "makelovegoal_destruct".} =
  self.village.reset()
  Goal_destruct(self)
