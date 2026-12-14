import api

proc destruct(self: SaplingBlockItem) {.impl: "saplingblockitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: SaplingBlockItem, aux: int32): int32 {.impl: "saplingblockitem_getLevelDataForAuxValue".} = aux

proc buildDescriptionName(self: SaplingBlockItem, inst: ItemInstance): string {.impl: "saplingblockitem_buildDescriptionName".} =
  Block.mSapling.buildDescriptionName(uint8(inst.getAuxValue() and 0xff))
