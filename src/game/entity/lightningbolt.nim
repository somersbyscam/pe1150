import api

proc construct(self: LightningBolt, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "lightningbolt_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkce4 = 0
  self.unkce8 = 0
  self.unkcec = 0
  self.unkcf0 = true
  self.unkf4 = 0x2f
  self.setGlobal(true)

proc reloadHardcoded(self: LightningBolt, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "lightningbolt_reloadHardcoded".} =
  self.unkce8 = 2
  self.unkce4 = int32(self.getLevel().getRandom().genrand_int32() shr 1)
  self.unkcec = int32(self.getLevel().getRandom().genrand_int32() mod 3'u32 + 1)

proc reloadHardcodedClient(self: LightningBolt, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "lightningbolt_reloadHardcodedClient".} =
  self.reloadHardcoded(a0, a1)

proc normalTick(self: LightningBolt) {.impl: "lightningbolt_normalTick".} =
  Entity_normalTick(self)
  let region = self.getRegion()
  let pos = initBlockPos(self.pos)
  var life = self.unkce8
  if life == 2:
    self.playSynchronizedSound(LevelSoundEvent(0x2c), self.pos, -1, false)
    self.playSynchronizedSound(LevelSoundEvent(0x2d), self.pos, -1, false)
    if self.shouldSetOnFire():
      let here = initBlockPos(self.getPos())

      if region.getMaterial(here).isType(MaterialType(0)) and Block.mFire.mayPlace(region, pos):
        discard region.setBlock(pos, Block.mFire.blockId, 2)
      for n in 0 ..< 4:
        let rx = int32(region.getLevel2().getRandom().genrand_int32() mod 3'u32)
        let ry = int32(region.getLevel2().getRandom().genrand_int32() mod 3'u32)
        let rz = int32(region.getLevel2().getRandom().genrand_int32() mod 3'u32)
        let cand = BlockPos(x: pos.x +% rx -% 1, y: pos.y +% ry -% 1, z: pos.z +% rz -% 1)
        if region.getMaterial(cand).isType(MaterialType(0)) and Block.mFire.mayPlace(region, pos):
          discard region.setBlock(pos, Block.mFire.blockId, 2)
    life = self.unkce8
  self.unkce8 = life -% 1
  if life <= 0:
    if self.unkcec == 0:
      self.remove()
    else:
      let roll = int32(region.getLevel2().getRandom().genrand_int32() mod 12'u32)
      if life <= -3 - roll:
        self.unkcec = self.unkcec -% 1
        self.unkce8 = 1
        self.unkce4 = int32(region.getLevel2().getRandom().genrand_int32() shr 1)
        if self.shouldSetOnFire():
          if region.getMaterial(pos).isType(MaterialType(0)) and Block.mFire.mayPlace(region, pos):
            discard region.setBlock(pos.x, pos.y, pos.z, Block.mFire.blockId, 2)
    life = self.unkce8
  if life >= 0:
    region.getDimension2().getWeather().setSkyFlashTime(3)
    if not self.getLevel().isClientSide() and self.unkcf0:
      let box = initAABB(self.pos.x + -3.0'f32, self.pos.y + -3.0'f32, -3.0'f32 + self.pos.z,
        self.pos.x + 3.0'f32, self.pos.y + 9.0'f32, self.pos.z + 3.0'f32)
      let found = region.getEntities(self, box)[]
      for other in found:
        let sensor = other.getDamageSensorComponent()
        if sensor == nil:
          other.onLightningHit()
        elif sensor[].recordDamage(self, EntityDamageCause(2), 0, false):
          other.onLightningHit()

proc shouldSetOnFire(self: LightningBolt): bool {.impl: "lightningbolt_shouldSetOnFire".} =
  let region = self.getRegion()
  if not self.unkcf0:
    return false
  if region.getLevel2().isClientSide():
    return false
  if not region.hasChunksAt(initBlockPos(self.pos), 10):
    return false
  if int32(region.getLevel2().getDifficulty()) < 2:
    return false
  region.getLevel2().getGameRules().getBool("dofiretick")

proc readAdditionalSaveData(self: LightningBolt, a0: CompoundTag) {.impl: "lightningbolt_readAdditionalSaveData".} =
  discard

proc addAdditionalSaveData(self: LightningBolt, a0: CompoundTag) {.impl: "lightningbolt_addAdditionalSaveData".} =
  discard

proc destruct(self: LightningBolt) {.impl: "lightningbolt_destruct".} =
  Entity_destruct(self)

proc getEntityTypeId(self: LightningBolt): int32 {.impl: "lightningbolt_getEntityTypeId".} =
  0x5d

proc shouldAlwaysRender(self: LightningBolt): bool {.impl: "lightningbolt_shouldAlwaysRender".} =
  true
