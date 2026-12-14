import api

proc construct(self: IronGolem, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "irongolem_construct".} =
  construct(Mob(self), definitions, identifier)
  self.golemVillage.reset()
  self.villageUpdateInterval = 0
  self.attackAnimationTick = 0
  self.offerFlowerTick = 0
  self.unkf4 = 0x30
  self.setPersistent()
  self.unke78 = 2.0'f32

proc getEntityTypeId(self: IronGolem): int32 {.impl: "irongolem_getEntityTypeId".} =
  0x314

proc useNewAi(self: IronGolem): bool {.impl: "irongolem_useNewAi".} =
  true

proc serverAiMobStep(self: IronGolem) {.impl: "irongolem_serverAiMobStep".} =
  let t = self.villageUpdateInterval
  self.villageUpdateInterval = t -% 1
  if t < 2:
    self.villageUpdateInterval = int32(self.random.genrand_int32() mod 50) + 0x46
    let villages = self.getLevel().getVillages()
    self.golemVillage = weak(villages.fetchClosestVillage2D(initBlockPos(self.pos), Villages.MAX_DOOR_DIST))
    if self.golemVillage.expired():
      self.clearRestriction()
    else:
      let village = self.golemVillage.lock()
      let center = village.getCenter()
      let radius = village.getRadius()
      self.restrictTo(center, float32(ftoi(float32(radius) * 0.6000000238418579'f32)))
  Mob_serverAiMobStep(self)

proc push(self: IronGolem, other: Entity, a1: bool) {.impl: "irongolem_push".} =
  if other.hasCategory(EntityCategory(4)) and other.getEntityTypeId() != 0xb21 and
      self.random.genrand_int32() mod 20 == 0:
    self.setTarget(other)
  Entity_push(self, other, a1)

proc aiStep(self: IronGolem) {.impl: "irongolem_aiStep".} =
  Mob_aiStep(self)
  if self.attackAnimationTick > 0:
    self.attackAnimationTick = self.attackAnimationTick - 1
  if self.offerFlowerTick > 0:
    self.offerFlowerTick = self.offerFlowerTick - 1

proc doHurtTarget(self: IronGolem, target: Entity): bool {.impl: "irongolem_doHurtTarget".} =
  self.attackAnimationTick = 10
  self.getLevel().broadcastEntityEvent(self, EntityEvent(4), 0)
  let source = newEntityDamageByEntitySource(self, EntityDamageCause(2))
  let damage = int32(self.random.genrand_int32() mod 15) + 7
  result = target.hurt(source, damage, true, false)
  if result:
    target.velocity.y = target.velocity.y + 0.4000000059604645'f32
  self.playSynchronizedSound(LevelSoundEvent(0x26), self.getAttachPos(EntityLocation(2)), -1, false)

proc handleEntityEvent(self: IronGolem, event: EntityEvent, data: int32) {.impl: "irongolem_handleEntityEvent".} =
  case int32(event)
  of 0x14:
    self.offerFlowerTick = 0
  of 0x13:
    self.offerFlowerTick = 400
  of 4:
    self.attackAnimationTick = 10
    self.playSynchronizedSound(LevelSoundEvent(0x26), self.getAttachPos(EntityLocation(2)), -1, false)
  else:
    Mob_handleEntityEvent(self, event, data)

proc getAttackAnimationTick(self: IronGolem): int32 {.impl: "irongolem_getAttackAnimationTick".} =
  self.attackAnimationTick

proc offerFlower(self: IronGolem, offer: bool) {.impl: "irongolem_offerFlower".} =
  self.getLevel().broadcastEntityEvent(self, EntityEvent(if offer: 0x13 else: 0x14), 0)

proc playStepSound(self: IronGolem, pos: BlockPos, blockId: int32) {.impl: "irongolem_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc getOfferFlowerTick(self: IronGolem): int32 {.impl: "irongolem_getOfferFlowerTick".} =
  self.offerFlowerTick

proc die(self: IronGolem, source: EntityDamageSource) {.impl: "irongolem_die".} =
  Mob_die(self, source)

proc getShadowRadius(self: IronGolem): float32 {.impl: "irongolem_getShadowRadius".} =
  let r = Entity_getShadowRadius(self) * 0.5'f32
  r * (if self.isBaby(): 0.5'f32 else: 1.0'f32)

proc destruct(self: IronGolem) {.impl: "irongolem_destruct".} =
  self.golemVillage.reset()
  Mob_destruct(self)
