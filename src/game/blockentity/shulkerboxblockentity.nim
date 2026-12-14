import api
import game/blockentity/blockentitycontainer

proc construct(self: ShulkerBoxBlockEntity, `type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos) {.impl: "shulkerboxblockentity_construct".} =
  construct(ChestBlockEntity(self), `type`, id, rendererId, pos, false)
  self.facing = 1
  self.setCustomNameSaved(true)
  self.rendererId = rendererId
  self.speed = 0.025
  self.unkcd = false
  self.unkd0 = 0.5

proc destruct(self: ShulkerBoxBlockEntity) {.impl: "shulkerboxblockentity_destruct".} =
  ChestBlockEntity_destruct(self)

proc createShulkerBoxBlockEntity(T: typedesc[ShulkerBoxBlockEntity], pos: BlockPos): ShulkerBoxBlockEntity {.impl: "shulkerboxblockentity_createShulkerBoxBlockEntity".} =
  newShulkerBoxBlockEntity(betShulkerBox, "ShulkerBox", BlockEntityRendererId(0xe), pos)

proc getName(self: ShulkerBoxBlockEntity): string {.impl: "shulkerboxblockentity_getName".} =
  "container.shulkerbox"

proc getMaxStackSize(self: ShulkerBoxBlockEntity): int32 {.impl: "shulkerboxblockentity_getMaxStackSize".} =
  1

proc onPlace(self: ShulkerBoxBlockEntity, region: BlockSource) {.impl: "shulkerboxblockentity_onPlace".} =
  discard

proc playOpenSound(self: ShulkerBoxBlockEntity, region: BlockSource) {.impl: "shulkerboxblockentity_playOpenSound".} =
  var x, y, z: float32
  self.getCenter(x, y, z)
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x3e), Vec3(x: x + 0.5'f32, y: y + 0.5'f32, z: 0.5'f32 + z), -1, EntityType(1), false, false)

proc playCloseSound(self: ShulkerBoxBlockEntity, region: BlockSource) {.impl: "shulkerboxblockentity_playCloseSound".} =
  var x, y, z: float32
  self.getCenter(x, y, z)
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x3f), Vec3(x: x + 0.5'f32, y: y + 0.5'f32, z: 0.5'f32 + z), -1, EntityType(1), false, false)

proc getFacingDir(self: ShulkerBoxBlockEntity): int32 {.impl: "shulkerboxblockentity_getFacingDir".} =
  self.facing.int32

proc setFacingDir(self: ShulkerBoxBlockEntity, facing: int8) {.impl: "shulkerboxblockentity_setFacingDir".} =
  self.facing = facing
  self.facingChanged = true

proc tick(self: ShulkerBoxBlockEntity, region: BlockSource) {.impl: "shulkerboxblockentity_tick".} =
  if self.facingChanged:
    if not region.getLevel2().isClientSide():
      let dimension = region.getDimension2()
      let packet = self.getUpdatePacket(region)
      packet.unk8 = 1
      dimension.sendBroadcast(packet, nil)
      self.facingChanged = false
  ChestBlockEntity_tick(self, region)

proc getObstructionAABB(self: ShulkerBoxBlockEntity): AABB {.impl: "shulkerboxblockentity_getObstructionAABB".} =
  let box = initAABB(Vec3(x: 0'f32, y: 0'f32, z: 0'f32), Vec3(x: 1.0'f32, y: self.unkd0, z: 1.0'f32))
  let f = self.facing
  var dx = int32(f == 5)
  if f == 4:
    dx = -1
  var dz = int32(f == 3)
  if f == 2:
    dz = -1
  let dy = (if f == 0: -1'i32 else: 0'i32) or int32(f == 1)
  box.translated(initVec3(BlockPos(x: dx +% self.position.x, y: dy +% self.position.y, z: dz +% self.position.z)))

proc load(self: ShulkerBoxBlockEntity, tag: CompoundTag) {.impl: "shulkerboxblockentity_load".} =
  ChestBlockEntity_load(self, tag)
  self.facing = cast[int8](tag.getByte("facing"))

proc save(self: ShulkerBoxBlockEntity, tag: CompoundTag): bool {.impl: "shulkerboxblockentity_save".} =
  tag.putByte("facing", cast[uint8](self.facing))
  ChestBlockEntity_save(self, tag)

proc getUpdatePacket(self: ShulkerBoxBlockEntity, region: BlockSource): Packet {.impl: "shulkerboxblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: ShulkerBoxBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "shulkerboxblockentity_onUpdatePacket".} =
  self.load(tag)

proc canPushInItem(self: ShulkerBoxBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "shulkerboxblockentity_canPushInItem".} =
  if item.getId() == int32(Block.mShulkerBox.blockId.value):
    return false
  ChestBlockEntity_canPushInItem(self, region, slot, face, item)
