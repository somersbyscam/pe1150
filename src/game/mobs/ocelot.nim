import api

proc construct(self: Ocelot, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "ocelot_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 0x31
  self.unke78 = 1.2'f32

proc reloadHardcoded(self: Ocelot, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "ocelot_reloadHardcoded".} =
  if int32(initMethod) == 2 and not self.isBaby() and self.random.genrand_int32() mod 7 == 0:
    let region = self.getRegion()
    for i in 0 ..< 2:
      let level = region.getLevel2()
      let kitten = EntityFactory.createBornEntity(initEntityDefinitionIdentifier(EntityType(0x5316)), self)
      if kitten != nil:
        discard level.addEntity(region, kitten)

proc useNewAi(self: Ocelot): bool {.impl: "ocelot_useNewAi".} =
  true

proc removeWhenFarAway(self: Ocelot): bool {.impl: "ocelot_removeWhenFarAway".} =
  if not Mob_removeWhenFarAway(self):
    return false
  if self.isTame():
    return false
  self.tickCount > 0x960

proc getEntityTypeId(self: Ocelot): int32 {.impl: "ocelot_getEntityTypeId".} =
  0x5316

proc onBorn(self: Ocelot, father: Mob, mother: Mob) {.impl: "ocelot_onBorn".} =
  if father.getEntityTypeId() == 0x5316 and mother.getEntityTypeId() == 0x5316:
    self.setVariant(father.getVariant())

proc doHurtTarget(self: Ocelot, target: Entity): bool {.impl: "ocelot_doHurtTarget".} =
  if target == nil:
    return false
  target.hurt(newEntityDamageByEntitySource(self, EntityDamageCause(2)), 3, true, false)

proc serverAiMobStep(self: Ocelot) {.impl: "ocelot_serverAiMobStep".} =
  if self.getMoveControl() != nil:
    var sneak = false
    if self.getMoveControl().hasWanted():
      let speed = self.getMoveControl().getSpeedModifier()
      if zfNe(speed, 0.6000000238418579'f32):
        self.setSneaking(false)
        self.setSprinting(zfEq(speed, 1.3300000429153442'f32))
        return
      sneak = true
    self.setSneaking(sneak)
    self.setSprinting(false)

proc getBaseSpeed(self: Ocelot): float32 {.impl: "ocelot_getBaseSpeed".} =
  0.3'f32

proc onTame(self: Ocelot) {.impl: "ocelot_onTame".} =
  self.setSitting(true)

proc destruct(self: Ocelot) {.impl: "ocelot_destruct".} =
  Mob_destruct(self)
