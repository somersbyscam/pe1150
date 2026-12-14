import api

proc construct(self: Monster, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "monster_construct".} =
  construct(Mob(self), definitions, identifier)
  self.unkf98 = EntityUniqueID(id: 0)
  self.unkf4 = 3
  self.categories = self.categories or 4

proc aiStep(self: Monster) {.impl: "monster_aiStep".} =
  self.updateAttackAnim()
  if 0.5'f32 < self.getBrightness(1.0'f32):
    self.noActionTime += 2
  Mob_aiStep(self)

proc normalTick(self: Monster) {.impl: "monster_normalTick".} =
  Mob_normalTick(self)
  if not self.getLevel().isClientSide():
    if int32(self.getLevel().getDifficulty()) == 0:
      if not self.canExistInPeaceful():
        self.remove()

proc hurtImpl(self: Monster, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "monster_hurtImpl".} =
  if not Mob_hurtImpl(self, source, damage, knock, ignite):
    return false
  let attacker = source.getEntity()
  var ride = self.ride
  if attacker != nil and ride != nil:
    if ride.isRider(attacker):
      return true
    ride = self.ride
  if attacker == Entity(self):
    return true
  if ride == attacker:
    return true
  self.setTarget(nil)
  if attacker != nil and (attacker.getEntityTypeId() != 0x13f or not Player(attacker).abilities.getBool("instabuild")):
    self.setTarget(attacker)
    if attacker.hasCategory(EntityCategory(2)):
      self.unkf98 = attacker.getUniqueID()
  true

proc findAttackTarget(self: Monster): Entity {.impl: "monster_findAttackTarget".} =
  let target = self.getDimension().getNearestAttackablePlayer(self, 16.0'f32)
  if target == nil or not self.canSee(target) or target.abilities.getBool("invulnerable"):
    return nil
  Entity(target)

proc getWalkTargetValue(self: Monster, pos: BlockPos): float32 {.impl: "monster_getWalkTargetValue".} =
  let region = self.getRegion()
  if not self.fireImmune:
    let id = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
    if id.value == Block.mMagmaBlock.blockId.value:
      return -0.5'f32
  0.5'f32 - region.getBrightness(pos)

proc setNightly(self: Monster) {.impl: "monster_setNightly".} =
  self.setSurfaceMob(true)

proc isSurfaceMob(self: Monster): bool {.impl: "monster_isSurfaceMob".} =
  self.surfaceMob

proc readAdditionalSaveData(self: Monster, a0: CompoundTag) {.impl: "monster_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, a0)
  self.surfaceMob = a0.getBoolean("SpawnedByNight")

proc getExperienceReward(self: Monster): int32 {.impl: "monster_getExperienceReward".} =
  if 0 < self.unkd04:
    let armor = self.getEquipmentCount()
    return int32((self.getLevelConst().getRandom().genrand_int32() and 1'u32) + 1) * armor + 5
  0

proc addAdditionalSaveData(self: Monster, a0: CompoundTag) {.impl: "monster_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, a0)
  a0.putBoolean("SpawnedByNight", self.surfaceMob)

proc isDarkEnoughToSpawn(self: Monster): bool {.impl: "monster_isDarkEnoughToSpawn".} =
  let pos = initBlockPos(self.getPos())
  var brightness = self.getRegion().getRawBrightness(pos, true)
  let dimension = self.getRegion().getDimension2()
  if dimension.getWeather().isLightning():

    discard dimension.getSkyDarken()
    discard dimension.getSkyDarken()
    brightness = self.getRegion().getRawBrightness(pos, true)
    discard dimension.getSkyDarken()
  brightness.value < 8

proc canExistInPeaceful(self: Monster): bool {.impl: "monster_canExistInPeaceful".} =
  false

proc checkSpawnRules(self: Monster, a0: bool): bool {.impl: "monster_checkSpawnRules".} =
  let pair = self.getRegion().getBrightnessPair(initBlockPos(self.getPos()))
  if (self.random.genrand_int32() and 0x1f'u32) < uint32(pair.sky.value):
    return false
  if not self.isDarkEnoughToSpawn():
    return false
  Mob_checkSpawnRules(self, a0)

proc shouldDespawn(self: Monster): bool {.impl: "monster_shouldDespawn".} =
  let region = self.getRegion()
  if self.persistent:
    return false
  if not self.isDarkEnoughToSpawn():
    return true
  if not self.isSurfaceMob():
    return false
  region.getDimension2().isDay()

proc destruct(self: Monster) {.impl: "monster_destruct".} =
  Mob_destruct(self)
