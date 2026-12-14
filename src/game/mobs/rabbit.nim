import api

proc construct(self: Rabbit, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "rabbit_construct".} =
  construct(Animal(self), definitions, identifier)
  self.carrotsEaten = 0
  self.unkf4 = 0x35
  self.moreCarrotTicks = 0
  self.setSpeedModifier(0.0'f32)

proc getEntityTypeId(self: Rabbit): int32 {.impl: "rabbit_getEntityTypeId".} =
  0x1312

proc getRandomRabbitType(self: Rabbit): int32 {.impl: "rabbit_getRandomRabbitType".} =
  let region = self.getRegion()
  let biome = region.getBiome(initBlockPos(self.getPos()))
  let r = self.random.genrand_int32() mod 100
  if biome.isSnowCovered():
    return if r > 0x4f: 3 else: 1
  if int32(biome.getBiomeType()) == 1:
    return 4
  if r < 0x32:
    return 0
  if r < 0x5a: 5 else: 2

proc getJumpCompletion(self: Rabbit, a: float32): float32 {.impl: "rabbit_getJumpCompletion".} =
  let duration = self.getJumpDuration()
  if duration != 0:
    return (float32(self.unkd34) + a) / float32(duration)
  0.0'f32

proc newServerAiStep(self: Rabbit) {.impl: "rabbit_newServerAiStep".} =
  Mob_newServerAiStep(self)
  if self.carrotsEaten < 6:
    if self.moreCarrotTicks < 1:
      return
  else:
    self.moreCarrotTicks = 2000
  let r = self.random.genrand_int32()
  self.moreCarrotTicks = self.moreCarrotTicks - int32(r mod 3)
  if self.moreCarrotTicks < 1:
    self.carrotsEaten = 0
    self.moreCarrotTicks = 0

proc onSynchedDataUpdate(self: Rabbit, id: int32) {.impl: "rabbit_onSynchedDataUpdate".} =
  if id == 10 and self.getJumpDuration() > 0:
    self.doSprintParticleEffect()
  Entity_onSynchedDataUpdate(self, id)

proc addAdditionalSaveData(self: Rabbit, tag: CompoundTag) {.impl: "rabbit_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)
  tag.putInt("MoreCarrotTicks", self.moreCarrotTicks)
  tag.putInt("CarrotsEaten", self.carrotsEaten)

proc readAdditionalSaveData(self: Rabbit, tag: CompoundTag) {.impl: "rabbit_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)
  self.moreCarrotTicks = tag.getInt("MoreCarrotTicks")
  self.carrotsEaten = tag.getInt("CarrotsEaten")

proc doHurtTarget(self: Rabbit, target: Entity): bool {.impl: "rabbit_doHurtTarget".} =
  false

proc onBorn(self: Rabbit, father: Mob, mother: Mob) {.impl: "rabbit_onBorn".} =
  discard

proc getRabbitType(self: Rabbit): int32 {.impl: "rabbit_getRabbitType".} =
  self.getVariant()

proc setRabbitType(self: Rabbit, rabbitType: int32) {.impl: "rabbit_setRabbitType".} =
  self.setVariant(rabbitType)

proc readyToEat(self: Rabbit): bool {.impl: "rabbit_readyToEat".} =
  self.moreCarrotTicks == 0

proc wantsMoreFood(self: Rabbit): bool {.impl: "rabbit_wantsMoreFood".} =
  self.carrotsEaten < 6

proc eatCarrot(self: Rabbit) {.impl: "rabbit_eatCarrot".} =
  self.carrotsEaten = self.carrotsEaten +% 1
  self.moreCarrotTicks = 0x28

proc destruct(self: Rabbit) {.impl: "rabbit_destruct".} =
  Mob_destruct(self)
