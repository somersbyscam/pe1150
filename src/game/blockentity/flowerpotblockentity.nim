import api
import game/blockentity/blockentitycontainer

proc construct(self: FlowerPotBlockEntity, pos: BlockPos) {.impl: "flowerpotblockentity_construct".} =
  construct(BlockEntity(self), betFlowerPot, pos, "FlowerPot")
  self.plantItem = nil
  self.itemData = 0

proc save(self: FlowerPotBlockEntity, tag: CompoundTag): bool {.impl: "flowerpotblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  if self.plantItem != nil:
    tag.putShort("item", int16(self.plantItem.blockId.value))
    tag.putInt("mData", self.itemData)
  true

proc load(self: FlowerPotBlockEntity, tag: CompoundTag) {.impl: "flowerpotblockentity_load".} =
  BlockEntity_load(self, tag)
  if tag.contains("item"):
    let id = tag.getShort("item")
    let data = tag.getInt("mData")
    self.plantItem = Block.mBlocks[id]
    self.itemData = data

proc getUpdatePacket(self: FlowerPotBlockEntity, region: BlockSource): Packet {.impl: "flowerpotblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: FlowerPotBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "flowerpotblockentity_onUpdatePacket".} =
  self.load(tag)

proc setPlantItem(self: FlowerPotBlockEntity, plant: Block, data: int32) {.impl: "flowerpotblockentity_setPlantItem".} =
  self.plantItem = plant
  self.itemData = data

proc getPlantItem(self: FlowerPotBlockEntity): Block {.impl: "flowerpotblockentity_getPlantItem".} =
  self.plantItem

proc getItemData(self: FlowerPotBlockEntity): int32 {.impl: "flowerpotblockentity_getItemData".} =
  self.itemData

proc destruct(self: FlowerPotBlockEntity) {.impl: "flowerpotblockentity_destruct".} =
  BlockEntity_destruct(self)
