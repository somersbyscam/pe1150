import api
import entitydatautil

proc validateItem(self: ItemEntity) {.impl: "itementity_validateItem".} =
  if self.item.isNull() or not self.item.valid:
    self.remove()
  let it = self.item.item
  let blk = self.item.blockObj
  if it != nil and (cast[uint32](int32(it.id)) > 0x1ff or Item.mItems[it.id] == nil):
    self.remove()
  if blk == nil:
    if it == nil:
      self.remove()
      return
  elif Block.mBlocks[blk.blockId.value] == nil:
    self.remove()
  if self.item.count != 0:
    return
  self.remove()

proc reloadHardcoded(self: ItemEntity, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "itementity_reloadHardcoded".} =
  if self.initialized:
    return
  self.validateItem()
  self.setSize(0.25'f32, 0.25'f32)

proc construct(self: ItemEntity, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "itementity_construct".} =
  construct(Entity(self), definitions, identifier)
  self.item = initItemInstance()
  self.unkf4 = 4
  self.enableAutoSendPosRot(true)
  self.categories = self.categories or 0x400
  self.health = 5
  self.bobOffs = (Math.PI + Math.PI) * Math.random()
  discard self.item.assign(initItemInstance())
  self.unkd10 = 0
  self.lifeTime = 6000
  self.unkd14 = 0
  self.throwTime = 0
  self.setSize(0.25'f32, 0.25'f32)
  self.heightOffset = self.height * 0.5'f32
  self.rot.y = Math.random() * 360.0'f32
  self.velocity.x = Math.random() * 0.2'f32 + -0.1'f32
  self.velocity.z = Math.random() * 0.2'f32 + -0.1'f32
  self.velocity.y = 0.2'f32
  self.fromFishing = false

proc construct(self: ItemEntity, region: BlockSource, pos: Vec3, item: ItemInstance, throwTime: int32, a4: float32, fromFishing: bool) {.impl: "itementity_constructV2".} =
  construct(Entity(self), region, "itementity")
  self.item = initItemInstance(item)
  self.unkd10 = 0
  self.unkd14 = 0
  self.throwTime = throwTime
  self.bobOffs = (Math.PI + Math.PI) * Math.random()
  self.health = 5
  self.lifeTime = 6000
  self.fromFishing = fromFishing
  self.unkf4 = 4
  self.setPos(pos)
  self.categories = self.categories or 0x400

proc construct(self: ItemEntity, region: BlockSource) {.impl: "itementity_constructV3".} =
  construct(Entity(self), region, "itementity")
  self.item = initItemInstance()
  self.unkd10 = 0
  self.unkd14 = 0
  self.throwTime = 0
  self.bobOffs = (Math.PI + Math.PI) * Math.random()
  self.health = 5
  self.lifeTime = 6000
  self.fromFishing = false
  self.unkf4 = 4
  self.categories = self.categories or 0x400

proc destruct(self: ItemEntity) {.impl: "itementity_destruct".} =
  Entity_destruct(self)

proc getAddPacket(self: ItemEntity): Packet {.impl: "itementity_getAddPacket".} =
  newAddItemEntityPacket(self)

proc normalTick(self: ItemEntity) {.impl: "itementity_normalTick".} =
  Entity_normalTick(self)
  if 0 < self.unkd14 and self.unkd14 != 0xffff:
    self.unkd14 -= 1
  if 0 < self.throwTime:
    self.throwTime -= 1
  self.velocity.y = self.velocity.y + -0.04'f32
  let region = self.getRegion()
  if region.getMaterial(initBlockPos(self.pos)).isType(MaterialType(6)):
    self.velocity.y = 0.2'f32
    let u1 = self.getLevel().getRandom().genrand_int32()
    let u2 = self.getLevel().getRandom().genrand_int32()
    self.velocity.x = (negUnitFloat(u2) + unitFloat(u1)) * 0.2'f32
    let u3 = self.getLevel().getRandom().genrand_int32()
    let u4 = self.getLevel().getRandom().genrand_int32()
    self.velocity.z = (negUnitFloat(u4) + unitFloat(u3)) * 0.2'f32
    self.playSound(LevelSoundEvent(0x1a), self.getPos(), -1)
  self.pushOutOfBlocks(self.pos)
  self.move(self.velocity)
  var friction: float32
  if (self.unkd9 and self.velocity.y <= 0.0'f32) or self.onGround:
    let id = region.getBlockID(floorF(self.pos.x), floorF(self.aabb.min.y) -% 1, floorF(self.pos.z))
    if id.value == 0:
      friction = 0.58800006'f32
    else:
      friction = Block.mBlocks[id.value].getFriction() * 0.98'f32
  else:
    friction = 0.98'f32
  self.velocity.x = self.velocity.x * friction
  self.velocity.y = self.velocity.y * 0.98'f32
  self.velocity.z = friction * self.velocity.z
  self.unkd10 += 1
  if self.lifeTime <= self.unkd10:
    if self.item.item == nil or self.item.item.shouldDespawn:
      self.remove()
    else:
      self.unkd10 = 0

proc isInvulnerableTo(self: ItemEntity, a0: EntityDamageSource): bool {.impl: "itementity_isInvulnerableTo".} =
  if int32(a0.getCause()) == 10 or int32(a0.getCause()) == 0xb:
    if self.item.item == nil:
      return true
    if not self.item.item.explodable:
      return true
  Entity_isInvulnerableTo(self, a0)

proc canSynchronizeNewEntity(self: ItemEntity): bool {.impl: "itementity_canSynchronizeNewEntity".} =
  not self.removed

proc hurtImpl(self: ItemEntity, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "itementity_hurtImpl".} =
  self.markHurt()
  self.health = self.health -% damage
  if self.health < 1:
    self.remove()
  false

proc playerTouch(self: ItemEntity, player: Player) {.impl: "itementity_playerTouch".} =
  if not self.getLevel().isClientSide() and self.unkd14 == 0 and self.throwTime == 0:
    let count = int32(self.item.count)
    if player.isAlive():
      if player.getSupplies().canAdd(self.item):
        player.take(self, count)
        self.remove()

proc defineEntityData(T: typedesc[ItemEntity]) {.impl: "itementity_defineEntityData".} =
  discard

proc addAdditionalSaveData(self: ItemEntity, a0: CompoundTag) {.impl: "itementity_addAdditionalSaveData".} =
  a0.putShort("Health", int16(lo8(self.health)))
  a0.putShort("Age", lo16(self.unkd10))
  a0.putCompound("Item", self.item.save())
  a0.putInt64("OwnerID", self.entityData.getInt64(5))

proc readAdditionalSaveData(self: ItemEntity, a0: CompoundTag) {.impl: "itementity_readAdditionalSaveData".} =
  self.health = zext8(a0.getShort("Health"))
  self.unkd10 = int32(a0.getShort("Age"))
  let tag = a0.getCompound("Item")
  if tag != nil:
    self.item.load(tag)
  self.entityData.setInt64(5, a0.getInt64("OwnerID"))
  self.validateItem()

proc setSourceEntity(self: ItemEntity, source: Entity) {.impl: "itementity_setSourceEntity".} =
  self.entityData.setInt64(5, source.getUniqueID().id)

proc getSourceUniqueID(self: ItemEntity): EntityUniqueID {.impl: "itementity_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc isPushable(self: ItemEntity): bool {.impl: "itementity_isPushable".} =
  true

proc getEntityTypeId(self: ItemEntity): int32 {.impl: "itementity_getEntityTypeId".} =
  0x40

proc getHandleWaterAABB(self: ItemEntity): AABB {.impl: "itementity_getHandleWaterAABB".} =
  self.aabb
