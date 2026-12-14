import api
import game/entity/entitytypes

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

template mSinAt(idx: int32): float32 =
  Math.mSin[idx and 0xffff]

proc seedLazy(r: var Random, seed: uint32) {.raises: [].} =
  r.seed = seed
  r.mt[0] = seed
  for i in 1 .. 397:
    r.mt[i] = (r.mt[i - 1] shr 30 xor r.mt[i - 1]) * 0x6c078965'u32 + uint32(i)
  r.mti = 0x270
  r.haveNextNextGaussian = false
  r.nextNextGaussian = 0
  r.initedIdx = 0x18e

proc markDirty(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData(self: Entity, id: uint16, v: int8) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt8(kind: DataItemType.Byte, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData(self: Entity, id: uint16, v: int8) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Byte and DataItemInt8(item).data != v:
    DataItemInt8(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc setData(self: Entity, id: uint16, v: int32) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Int and DataItemInt(item).data != v:
    DataItemInt(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc construct(self: Slime, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "slime_construct".} =
  construct(Monster(self), definitions, identifier)
  self.targetSquish = 0
  self.unkfa4 = 0x1e
  self.squish = 0
  self.oldSquish = 0
  self.unkf4 = 0x19
  self.setData(2, 1'i32)
  self.defineData(0x19, 0'i8)

proc reloadHardcoded(self: Slime, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "slime_reloadHardcoded".} =
  if int32(initMethod) != 3:
    if int32(initMethod) == 2:
      self.setSlimeSize(1'i32 shl (self.random.genrand_int32() mod 3))
    return
  if not params.hasParameter("other"):
    return
  var other: Entity = nil
  if params.hasParameter("other"):
    other = params.getEntityParameter("other")
  if other != nil and other.hasType(EntityType(0xb25)):
    self.setSlimeSize(other.entityData.getInt(2) div 2)

proc getSlimeSize(self: Slime): int32 {.impl: "slime_getSlimeSize".} =
  self.entityData.getInt(2)

proc setSlimeSize(self: Slime, size: int32) {.impl: "slime_setSlimeSize".} =
  self.setData(2, size)
  if size < 2:
    self.addDefinitionGroup("minecraft:slime_small")
  elif size == 2:
    self.addDefinitionGroup("minecraft:slime_medium")
  else:
    self.addDefinitionGroup("minecraft:slime_large")

proc doPlayJumpSound(self: Slime): bool {.impl: "slime_doPlayJumpSound".} =
  self.getSlimeSize() > 0

proc doPlayLandSound(self: Slime): bool {.impl: "slime_doPlayLandSound".} =
  self.getSlimeSize() > 2

proc playJumpSound(self: Slime) {.impl: "slime_playJumpSound".} =
  if self.doPlayJumpSound():
    let sound = self.getSquishSound()
    self.playSound(sound, self.getAttachPos(EntityLocation(0)), -1)

proc playLandSound(self: Slime) {.impl: "slime_playLandSound".} =
  if self.doPlayLandSound():
    let sound = self.getSquishSound()
    self.playSound(sound, self.getAttachPos(EntityLocation(0)), -1)

proc getSquishSound(self: Slime): LevelSoundEvent {.impl: "slime_getSquishSound".} =
  if self.getSlimeSize() < 2: LevelSoundEvent(0x16) else: LevelSoundEvent(0x15)

proc getShadowRadius(self: Slime): float32 {.impl: "slime_getShadowRadius".} =
  float32(self.getSlimeSize()) * 0.25'f32

proc addAdditionalSaveData(self: Slime, tag: CompoundTag) {.impl: "slime_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  tag.putByte("Size", uint8(self.entityData.getInt(2) and 0xff))

proc readAdditionalSaveData(self: Slime, tag: CompoundTag) {.impl: "slime_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  var size = int32(tag.getByte("Size"))
  if size == 0:
    size = 1
  self.setSlimeSize(size)

proc aiStep(self: Slime) {.impl: "slime_aiStep".} =
  Monster_aiStep(self)

proc normalTick(self: Slime) {.impl: "slime_normalTick".} =
  if not self.getLevel().isClientSide() and int32(self.getLevel().getDifficulty()) == 0 and
      self.entityData.getInt(2) > 0:
    self.remove()
  let s = (self.targetSquish - self.squish) * 0.5'f32 + self.squish
  self.squish = s
  self.oldSquish = s
  let wasOnGround = self.onGround
  Monster_normalTick(self)
  if not wasOnGround and self.onGround:
    self.justLanded()
  elif wasOnGround and not self.onGround:
    self.targetSquish = 1.0'f32
    self.setData(0x19, 2'i8)
    self.playJumpSound()
  self.decreaseSquish()

proc justLanded(self: Slime) {.impl: "slime_justLanded".} =
  let size = self.entityData.getInt(2)
  if size > 0:
    let pi = Math.PI
    let radius = float32(size) * 0.5'f32
    var i = 0'i32
    while true:
      let r1 = self.random.genrand_int32()
      let r2 = self.random.genrand_int32()
      let dist = float32(float64(r2) * 2.3283064365386963e-10) * 0.5'f32 + 0.5'f32
      let ang = float32(float64(r1) * 2.3283064365386963e-10) * (pi + pi) * Math.mSinScale
      let s = mSinAt(ftoi(ang))
      let c = mSinAt(ftoi(ang + 16384.0'f32))
      let below = self.getBlockOnPos()
      let level = self.getLevel()
      let p = Vec3(x: s * radius * dist + self.pos.x, y: float32(below.y +% 1), z: c * radius * dist + self.pos.z)
      discard level.addParticle(ParticleType(self.unkfa4), p, Vec3(x: 0, y: 0, z: 0), 0)
      inc i
      if i >= size shl 3:
        break
  self.targetSquish = -0.5'f32
  self.setData(0x19, 1'i8)
  self.playLandSound()

proc justJumped(self: Slime) {.impl: "slime_justJumped".} =
  self.targetSquish = 1.0'f32
  self.setData(0x19, 2'i8)
  self.playJumpSound()

proc playerTouch(self: Slime, player: Player) {.impl: "slime_playerTouch".} =
  Mob_playerTouch(self, player)
  if self.canDealDamage():
    let size = self.entityData.getInt(2)
    let target = Vec3(x: player.pos.x, y: player.aabb.min.y, z: player.pos.z)
    if self.canSee(player):
      let reach = float64(size) * 0.6
      if not (float64(self.distanceToSqr(target)) >= reach * reach):
        let source = newEntityDamageByEntitySource(self, EntityDamageCause(2))
        let damage = ftoi(self.getAttribute(SharedAttributes.ATTACK_DAMAGE).getCurrentValue())
        if player.hurt(source, damage, true, false):
          self.playSynchronizedSound(LevelSoundEvent(0x27), self.getAttachPos(EntityLocation(2)), -1, false)
          self.setPersistent()

proc createChild(self: Slime, size: int32): Slime {.impl: "slime_createChild".} =
  let name = GlobalScope.entityTypeToString(EntityType(0xb25), EntityTypeNamespaceRules(1))
  Slime(EntityFactory.createBornEntity(initEntityDefinitionIdentifier(name), self))

proc remove(self: Slime) {.impl: "slime_remove".} =
  if not self.getLevel().isClientSide() and self.entityData.getInt(2) >= 2 and self.getHealth() <= 0:
    let count = int32(self.random.genrand_int32() mod 3)
    var i = 0'i32
    while true:
      let child = self.createChild(i)
      if self.isPersistent():
        child.setPersistent()
      discard self.getLevel().addEntity(self.getRegion(), child)
      if i > count:
        break
      inc i
  Entity_remove(self)

proc onSynchedDataUpdate(self: Slime, id: int32) {.impl: "slime_onSynchedDataUpdate".} =
  if id == 0x19:
    let state = self.entityData.getInt8(0x19)
    if state == 2:
      self.targetSquish = 1.0'f32
      self.setData(0x19, 2'i8)
      self.playJumpSound()
    elif state == 1:
      self.justLanded()
  Entity_onSynchedDataUpdate(self, id)

proc getEntityTypeId(self: Slime): int32 {.impl: "slime_getEntityTypeId".} =
  0xb25

proc canDealDamage(self: Slime): bool {.impl: "slime_canDealDamage".} =
  self.getSlimeSize() > 1

proc useNewAi(self: Slime): bool {.impl: "slime_useNewAi".} =
  true

proc findAttackTarget(self: Slime): Entity {.impl: "slime_findAttackTarget".} =
  if not (self.getBrightness(1.0'f32) >= 0.5'f32):
    return self.getDimension().getNearestPlayer(self, 16.0'f32)
  nil

proc decreaseSquish(self: Slime) {.impl: "slime_decreaseSquish".} =
  self.targetSquish = self.targetSquish * 0.6'f32

proc checkSpawnRules(self: Slime, fromSpawner: bool): bool {.impl: "slime_checkSpawnRules".} =
  let pos = initBlockPos(self.pos)
  if int32(self.getLevel().getLevelData().getGenerator()) == 2 and (self.random.genrand_int32() and 3) != 1:
    return false
  if int32(self.getLevel().getDifficulty()) == 0:
    return false
  block rules:
    if fromSpawner:
      let f = self.random.nextFloat()
      if self.getRegion().getDimension2().getMoonBrightness() <= f:
        return false
      if self.random.nextFloat() >= 0.5'f32:
        return false
    else:
      let biome = self.getRegion().getBiome(pos)
      if biome.isSame(Biome.swampland) and not (self.pos.y <= 50.0'f32) and not (self.pos.y >= 70.0'f32):
        if not (self.random.nextFloat() >= 0.5'f32):
          let f = self.random.nextFloat()
          if not (f >= self.getRegion().getDimension2().getMoonBrightness()):
            break rules
      var r: Random
      let cp = initChunkPos(pos)
      seedLazy(r, cast[uint32](cp.x) * 0x1f1f1f1f'u32 xor cast[uint32](cp.z))
      if not (self.pos.y < 40.0'f32) or r.genrand_int32() mod 10 != 0:
        return false
  Mob_checkSpawnRules(self, fromSpawner)

proc getSquishValue(self: Slime): float32 {.impl: "slime_getSquishValue".} =
  self.squish

proc getOldSquishValue(self: Slime): float32 {.impl: "slime_getOldSquishValue".} =
  self.oldSquish

proc getTargetSquish(self: Slime): float32 {.impl: "slime_getTargetSquish".} =
  self.targetSquish

proc getExperienceReward(self: Slime): int32 {.impl: "slime_getExperienceReward".} =
  if self.unkd04 < 1:
    return 0
  self.entityData.getInt(2)

proc destruct(self: Slime) {.impl: "slime_destruct".} =
  Mob_destruct(self)
