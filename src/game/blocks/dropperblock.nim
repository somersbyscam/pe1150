import api
import game/blocks/blockstypes
from game/blocks/dispenserblock import tryEjectFromSlot

proc construct(self: DropperBlock, name: string, id: int32) {.impl: "dropperblock_construct".} =
  construct(DispenserBlock(self), name, id)
  self.blockEntityType = BlockEntityType(0xe)

proc getAttachedFace(T: typedesc[DropperBlock], aux: int32): int32 {.impl: "dropperblock_getAttachedFace".} =
  int32(Facing.DIRECTIONS[int(stateValue(Block.mDropper, 0xf, uint8(aux and 0xff)) mod 6)])

proc getResource(self: DropperBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "dropperblock_getResource".} =
  int32(Block.mDropper.blockId.value)

proc asItemInstance(self: DropperBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "dropperblock_asItemInstance".} =
  initItemInstance(Block.mDropper, 1, 3)

proc getSilkTouchItemInstance(self: DropperBlock, aux: uint8): ItemInstance {.impl: "dropperblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mDropper, 1, 3)

proc dispenseFrom(self: DropperBlock, region: BlockSource, pos: BlockPos) {.impl: "dropperblock_dispenseFrom".} =
  let be = region.getBlockEntity(pos)
  if be != nil:
    let dbe = DropperBlockEntity(be)
    let slot = dbe.getRandomSlot()
    if slot < 0:
      region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), initVec3(pos), 0x4b0, nil)
    else:
      let attached = dbe.getAttachedContainer(region)
      if attached == nil:
        let item = dbe.getItem(slot)
        if item.valid and item.item != nil and not item.isNull():
          let at = self.getDispensePosition(region, initVec3(pos))
          let dir = int32(self.getFacing(int32(region.getData(pos))))
          if not tryEjectFromSlot(region, at, int8(dir), item, dbe.container, slot): return
          region.getLevel2().broadcastLevelEvent(LevelEvent(2000), at, Facing.STEP_X[dir] + 4 + Facing.STEP_Z[dir] * 3, nil)
          region.getLevel2().broadcastLevelEvent(LevelEvent(1000), initVec3(pos), 1000, nil)
          dbe.setChanged()
          dbe.container.setContainerChanged(slot)
      else:
        dbe.pushOutItems(region, attached)

proc destruct(self: DropperBlock) {.impl: "dropperblock_destruct".} =
  Block_destruct(self)
