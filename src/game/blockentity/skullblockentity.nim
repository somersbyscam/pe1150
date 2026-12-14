import api
import game/blockentity/blockentitycontainer

proc construct(self: SkullBlockEntity, pos: BlockPos) {.impl: "skullblockentity_construct".} =
  construct(BlockEntity(self), betSkull, pos, "Skull")
  self.skullType = -1
  self.rotation = 0
  self.mouthMoving = false
  self.mouthTickCount = 0
  self.rendererId = BlockEntityRendererId(4)

proc save(self: SkullBlockEntity, tag: CompoundTag): bool {.impl: "skullblockentity_save".} =
  if self.skullType == -1:
    return false
  if not BlockEntity_save(self, tag):
    return false
  tag.putByte("SkullType", uint8(self.skullType and 0xff))
  tag.putByte("Rot", uint8(self.rotation and 0xff))
  tag.putBoolean("MouthMoving", self.mouthMoving)
  true

proc load(self: SkullBlockEntity, tag: CompoundTag) {.impl: "skullblockentity_load".} =
  BlockEntity_load(self, tag)
  self.skullType = int32(tag.getByte("SkullType"))
  self.rotation = int32(tag.getByte("Rot"))
  self.mouthMoving = tag.getBoolean("MouthMoving")

proc getUpdatePacket(self: SkullBlockEntity, region: BlockSource): Packet {.impl: "skullblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  if not self.save(tag):
    return nil
  updatePacket(self.position, tag)

proc onUpdatePacket(self: SkullBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "skullblockentity_onUpdatePacket".} =
  self.load(tag)

proc onChanged(self: SkullBlockEntity, region: BlockSource) {.impl: "skullblockentity_onChanged".} =
  if self.skullType != -1:
    if not region.getLevel2().isClientSide():
      discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc getSkullType(self: SkullBlockEntity): int32 {.impl: "skullblockentity_getSkullType".} =
  self.skullType

proc setSkullType(self: SkullBlockEntity, skullType: SkullBlockEntitySkullType) {.impl: "skullblockentity_setSkullType".} =
  self.skullType = if skullType.int32 < 6: skullType.int32 else: 3

proc setSkullType(self: SkullBlockEntity, skullType: int32) {.impl: "skullblockentity_setSkullTypeV2".} =
  self.skullType = if skullType < 6: skullType else: 3

proc getRotation(self: SkullBlockEntity): int32 {.impl: "skullblockentity_getRotation".} =
  self.rotation

proc setRotation(self: SkullBlockEntity, rotation: int32) {.impl: "skullblockentity_setRotation".} =
  self.rotation = rotation

proc getMouthAnimation(self: SkullBlockEntity, alpha: float32): float32 {.impl: "skullblockentity_getMouthAnimation".} =
  result = float32(self.mouthTickCount)
  if self.mouthMoving:
    result += alpha

proc tick(self: SkullBlockEntity, region: BlockSource) {.impl: "skullblockentity_tick".} =
  BlockEntity_tick(self, region)
  if not region.getLevel2().isClientSide() and self.skullType == 5:
    let strength = region.getDimension2().getCircuitSystem()[].getStrength(self.position)
    let wasMoving = self.mouthMoving
    self.mouthMoving = strength != 0
    if wasMoving != self.mouthMoving:
      self.setChanged()
  self.mouthTickCount = self.mouthTickCount +% int32(self.mouthMoving)

proc onPlace(self: SkullBlockEntity, region: BlockSource) {.impl: "skullblockentity_onPlace".} =
  if self.skullType == -1:
    let data = region.getBlockAndData(self.position).data
    self.skullType = if data < 6: int32(data) else: 3

proc destruct(self: SkullBlockEntity) {.impl: "skullblockentity_destruct".} =
  BlockEntity_destruct(self)
