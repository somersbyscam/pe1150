import api

proc construct(self: Animal, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "animal_construct".} =
  construct(Mob(self), definitions, identifier)
  self.categories = self.categories or 0x10

proc isInvulnerableTo(self: Animal, a0: EntityDamageSource): bool {.impl: "animal_isInvulnerableTo".} =
  if self.riders.len == 0 or self.riders[0] == nil or self.riders[0] != a0.getEntity():
    return Entity_isInvulnerableTo(self, a0)
  true

proc hurtImpl(self: Animal, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "animal_hurtImpl".} =
  Mob_hurtImpl(self, source, damage, knock, ignite)

proc getAmbientSoundPostponeTicks(self: Animal): int32 {.impl: "animal_getAmbientSoundPostponeTicks".} =
  240

proc getWalkTargetValue(self: Animal, pos: BlockPos): float32 {.impl: "animal_getWalkTargetValue".} =
  let region = self.getRegion()
  let id = region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  if id.value == Block.mGrass.blockId.value:
    return 10.0'f32
  if not self.fireImmune and id.value == Block.mMagmaBlock.blockId.value:
    return -0.5'f32
  region.getBrightness(pos) + -0.5'f32

proc getExperienceReward(self: Animal): int32 {.impl: "animal_getExperienceReward".} =
  if 0 < self.unkd04:
    if not self.isBaby():
      return int32(self.getLevelConst().getRandom().genrand_int32() and 1'u32) + 1
  0

proc destruct(self: Animal) {.impl: "animal_destruct".} =
  Mob_destruct(self)
