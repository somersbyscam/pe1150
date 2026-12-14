import api

proc destruct(self: LeafBlockItem) {.impl: "leafblockitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: LeafBlockItem, aux: int32): int32 {.impl: "leafblockitem_getLevelDataForAuxValue".} =
  let st = Block.mLeaves.getBlockState(BlockStateBlockStates(0x1d))
  let shift = (st.endBit + 1'u32 - st.numBits) and 0x1f
  int32((((not st.getMask()) and cast[uint32](aux)) or (1'u32 shl shift)) and 0xff)

proc buildDescriptionName(self: LeafBlockItem, inst: ItemInstance): string {.impl: "leafblockitem_buildDescriptionName".} =
  let name = self.parentBlock.buildDescriptionName(uint8(inst.getAuxValue() and 0xff))
  if name.len == 0:
    return Item_buildDescriptionName(self, inst)
  name
