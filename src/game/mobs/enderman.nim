import api

proc nextFloat(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc markDirty(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData(self: Entity, id: uint16, v: int16) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemShort(kind: DataItemType.Short, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData(self: Entity, id: uint16, v: int16) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Short and DataItemShort(item).data != v:
    DataItemShort(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc construct(self: EnderMan, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "enderman_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x1a
  self.defineData(0x17, 0'i16)
  self.defineData(0x18, 0'i16)
  self.unkfa0 = false
  if not EnderMan.mMayTakeIsSetup:
    EnderMan.mMayTakeIsSetup = true
    EnderMan.mMayTake[Block.mGrass.blockId.value] = true
    EnderMan.mMayTake[Block.mDirt.blockId.value] = true
    EnderMan.mMayTake[Block.mSand.blockId.value] = true
    EnderMan.mMayTake[Block.mGravel.blockId.value] = true
    EnderMan.mMayTake[Block.mYellowFlower.blockId.value] = true
    EnderMan.mMayTake[Block.mRedFlower.blockId.value] = true
    EnderMan.mMayTake[Block.mBrownMushroom.blockId.value] = true
    EnderMan.mMayTake[Block.mRedMushroom.blockId.value] = true
    EnderMan.mMayTake[Block.mTNT.blockId.value] = true
    EnderMan.mMayTake[Block.mCactus.blockId.value] = true
    EnderMan.mMayTake[Block.mClay.blockId.value] = true
    EnderMan.mMayTake[Block.mPumpkin.blockId.value] = true
    EnderMan.mMayTake[Block.mMelon.blockId.value] = true
    EnderMan.mMayTake[Block.mMycelium.blockId.value] = true
  self.unke78 = 1.1'f32
  self.footSize = 1.0625'f32

proc addAdditionalSaveData(self: EnderMan, tag: CompoundTag) {.impl: "enderman_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  tag.putShort("carried", self.entityData.getShort(0x17) and 0xff)
  tag.putShort("carriedData", self.entityData.getShort(0x18) and 0xff)

proc getCarryingBlock(self: EnderMan): FullBlock {.impl: "enderman_getCarryingBlock".} =
  let id = self.entityData.getShort(0x17)
  let data = self.entityData.getShort(0x18)
  FullBlock(id: BlockID(value: uint8(id and 0xff)), data: uint8(data and 0xff))

proc readAdditionalSaveData(self: EnderMan, tag: CompoundTag) {.impl: "enderman_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  let id = tag.getShort("carried")
  let data = tag.getShort("carriedData")
  self.setData(0x17, id and 0xff)
  self.setData(0x18, data and 0xff)

proc setCarryingBlock(self: EnderMan, blk: FullBlock) {.impl: "enderman_setCarryingBlock".} =
  self.setData(0x17, int16(blk.id.value))
  self.setData(0x18, int16(blk.data))

proc normalTick(self: EnderMan) {.impl: "enderman_normalTick".} =
  if self.random.genrand_int32() mod 5 == 0:
    block:
      let x = self.pos.x
      let fx = self.random.nextFloat() + -0.5'f32
      let w = self.width
      let y = self.pos.y + -0.25'f32
      let fy = self.random.nextFloat()
      let z = self.pos.z
      let h = self.height
      let fz = self.random.nextFloat()
      let w2 = self.width
      let dx = self.random.nextFloat() + -0.5'f32
      let dy = -self.random.nextFloat()
      let dz = self.random.nextFloat() + -0.5'f32
      let level = self.getLevel()
      let dir = Vec3(x: dx + dx, y: dy, z: dz + dz)
      let p = Vec3(x: fx * w + x, y: fy * h + y, z: (fz + -0.5'f32) * w2 + z)
      discard level.addParticle(ParticleType(0x14), p, dir, 0)
    block:
      let x = self.pos.x
      let fx = self.random.nextFloat()
      let w = self.width
      let y = self.pos.y
      let fy = self.random.nextFloat()
      let z = self.pos.z
      let h = self.height
      let fz = self.random.nextFloat()
      let w2 = self.width
      let dx = self.random.nextFloat() + -0.5'f32
      let dy = -self.random.nextFloat()
      let dz = self.random.nextFloat() + -0.5'f32
      let level = self.getLevel()
      let dir = Vec3(x: dx + dx, y: dy, z: dz + dz)
      let p = Vec3(x: (fx + -0.5'f32) * w + x, y: fy * h + (-0.25'f32 + y), z: (fz + -0.5'f32) * w2 + z)
      discard level.addParticle(ParticleType(0x14), p, dir, 0)
  Monster_normalTick(self)

proc aiStep(self: EnderMan) {.impl: "enderman_aiStep".} =
  self.jumping = false
  Monster_aiStep(self)

proc newServerAiStep(self: EnderMan) {.impl: "enderman_newServerAiStep".} =
  if self.unkfa0:
    let target = self.getTarget()
    if target != nil and not target.isAlive():
      self.setTarget(nil)
      self.unkfa0 = false
  if self.isInWaterOrRain():
    discard self.hurt(newEntityDamageSource(EntityDamageCause(9)), 1, true, false)
  if self.getTarget() == nil:
    self.unkfa0 = false
  Mob_newServerAiStep(self)

proc getEntityTypeId(self: EnderMan): int32 {.impl: "enderman_getEntityTypeId".} =
  0xb26

proc teleport(self: EnderMan): bool {.impl: "enderman_teleport".} =
  if self.getTeleportComponent() == nil:
    return false
  self.getTeleportComponent()[].randomTeleport()

proc checkSpawnRules(self: EnderMan, fromSpawner: bool): bool {.impl: "enderman_checkSpawnRules".} =
  if int32(self.getRegion().getDimension2().getId()) == 2:
    return true
  Monster_checkSpawnRules(self, fromSpawner)

proc canBeAffectedByArrow(self: EnderMan, effect: MobEffectInstance): bool {.impl: "enderman_canBeAffectedByArrow".} =
  false

proc hurtEffects(self: EnderMan, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "enderman_hurtEffects".} =
  if damage > 0 and damage < self.getHealth() and self.getTeleportComponent() != nil:
    discard self.getTeleportComponent()[].randomTeleport()
  Mob_hurtEffects(self, source, damage, knock, ignite)

proc hurtImpl(self: EnderMan, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "enderman_hurtImpl".} =
  if source.isEntitySource() and source.getEntity().hasCategory(EntityCategory(1)):
    if self.getLevel().isClientSide() or not source.getEntity().isCreative():
      self.unkfa0 = true
      self.setPersistent()
  let damager = source.getDamagingEntity()
  if int32(source.getCause()) == 3 and
      (damager == nil or (damager.getEntityTypeId() != 0x400056 and damager.getEntityTypeId() != 0x400065)):
    self.unkfa0 = false
    for i in 0 ..< 0x40:
      if self.getLevel().isClientSide():
        return true
      if self.getTeleportComponent() != nil and self.getTeleportComponent()[].randomTeleport():
        return true
    return false
  if self.random.genrand_int32() mod 10 != 0 and damage < self.getHealth() and self.getTeleportComponent() != nil:
    discard self.getTeleportComponent()[].randomTeleport()
  Monster_hurtImpl(self, source, damage, knock, ignite)

proc destruct(self: EnderMan) {.impl: "enderman_destruct".} =
  Mob_destruct(self)
