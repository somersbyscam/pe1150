import api

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc floorInt(v: float32): int32 {.inline, raises: [].} =
  result = ftoi(v)
  if v < float32(result):
    result = result -% 1

proc construct(self: Bat, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "bat_construct".} =
  construct(Mob(self), definitions, identifier)
  self.unkf98 = true
  self.unkf9c = [0'i32, 0, 0]
  self.unkf4 = 10
  self.categories = self.categories or 0x800
  self.setResting(true)

proc getEntityTypeId(self: Bat): int32 {.impl: "bat_getEntityTypeId".} =
  0x8113

proc isPushable(self: Bat): bool {.impl: "bat_isPushable".} =
  false

proc push(self: Bat, other: Entity, a1: bool) {.impl: "bat_push".} =
  discard

proc pushEntities(self: Bat) {.impl: "bat_pushEntities".} =
  discard

proc getExperienceReward(self: Bat): int32 {.impl: "bat_getExperienceReward".} =
  0

proc useNewAi(self: Bat): bool {.impl: "bat_useNewAi".} =
  true

proc normalTick(self: Bat) {.impl: "bat_normalTick".} =
  Mob_normalTick(self)
  if not self.isResting():
    let was = self.unkf98
    self.unkf98 = false
    self.velocity.y = self.velocity.y * 0.6000000238418579'f32
    if was:
      self.playSynchronizedSound(LevelSoundEvent(0x1f), self.getPos(), -1, false)
  else:
    self.unkf98 = true
    self.velocity.z = 0
    self.velocity.y = 0
    self.velocity.x = 0
    self.pos.y = (1.0'f32 - self.height) + float32(floorInt(self.pos.y))

proc newServerAiStep(self: Bat) {.impl: "bat_newServerAiStep".} =
  Mob_newServerAiStep(self)
  let region = self.getRegion()
  if not self.isResting():
    if self.random.genrand_int32() mod 100 == 0 and
        region.isSolidBlockingBlock(floorInt(self.pos.x), ftoi(self.pos.y) + 1, floorInt(self.pos.z)):
      self.setResting(true)
  else:
    if region.isSolidBlockingBlock(floorInt(self.pos.x), ftoi(self.pos.y) + 1, floorInt(self.pos.z)):
      if self.random.genrand_int32() mod 200 == 0:
        self.yHeadRot = self.random.nextFloat() * 360.0'f32
      if region.getDimension2().getNearestPlayer(self, 4.0'f32) == nil:
        return
    self.setResting(false)

proc checkFallDamage(self: Bat, distance: float32, onGround: bool) {.impl: "bat_checkFallDamage".} =
  discard

proc hurtImpl(self: Bat, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "bat_hurtImpl".} =
  if not self.getRegion().getLevel2().isClientSide() and self.isResting():
    self.setResting(false)
  Mob_hurtImpl(self, source, damage, knock, ignite)

proc readAdditionalSaveData(self: Bat, tag: CompoundTag) {.impl: "bat_readAdditionalSaveData".} =
  Mob_readAdditionalSaveData(self, tag)
  self.setStatusFlag(EntityFlags(0x16), tag.getByte("BatFlags") != 0)

proc addAdditionalSaveData(self: Bat, tag: CompoundTag) {.impl: "bat_addAdditionalSaveData".} =
  Mob_addAdditionalSaveData(self, tag)
  tag.putByte("BatFlags", uint8(ord(self.getStatusFlag(EntityFlags(0x16)))))

proc checkSpawnRules(self: Bat, fromSpawner: bool): bool {.impl: "bat_checkSpawnRules".} =
  if not fromSpawner:
    let region = self.getRegion()
    let y = floorInt(self.aabb.min.y)
    if y >= int32(self.getDimension().seaLevel):
      return false
    let brightness = region.getRawBrightness(floorInt(self.pos.x), y, floorInt(self.pos.z), true)
    let roll = self.random.genrand_int32() and 3
    if uint32(brightness.value) > uint32(roll):
      return false
  Mob_checkSpawnRules(self, fromSpawner)

proc destruct(self: Bat) {.impl: "bat_destruct".} =
  Mob_destruct(self)
