import api
import game/blockentity/blockentitycontainer

proc construct(self: BedBlockEntity, pos: BlockPos) {.impl: "bedblockentity_construct".} =
  construct(BlockEntity(self), betBed, pos, "bed")
  self.rendererId = BlockEntityRendererId(16)

proc tick(self: BedBlockEntity, region: BlockSource) {.impl: "bedblockentity_tick".} =
  discard

proc getUpdatePacket(self: BedBlockEntity, region: BlockSource): Packet {.impl: "bedblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: BedBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "bedblockentity_onUpdatePacket".} =
  self.load(tag)

proc load(self: BedBlockEntity, tag: CompoundTag) {.impl: "bedblockentity_load".} =
  BlockEntity_load(self, tag)
  if not tag.contains("color"):
    self.color = 0xe
  else:
    self.color = int32(tag.getByte("color"))
    if 0xf < self.color:
      self.color = 0xe

proc save(self: BedBlockEntity, tag: CompoundTag): bool {.impl: "bedblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putByte("color", uint8(self.color and 0xff))
  true

proc getName(self: BedBlockEntity): string {.impl: "bedblockentity_getName".} =
  "tile.bed.name"

proc destruct(self: BedBlockEntity) {.impl: "bedblockentity_destruct".} =
  BlockEntity_destruct(self)
