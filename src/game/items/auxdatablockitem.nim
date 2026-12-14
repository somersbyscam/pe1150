import api

proc construct(self: AuxDataBlockItem, name: string, id: int32, parentBlock: Block) {.impl: "auxdatablockitem_construct".} =
  construct(BlockItem(self), name, id)
  self.parentBlock = parentBlock
  discard Item_setMaxDamage(self, 0)
  discard self.setStackedByData(true)

proc getLevelDataForAuxValue(self: AuxDataBlockItem, aux: int32): int32 {.impl: "auxdatablockitem_getLevelDataForAuxValue".} = aux

proc buildDescriptionName(self: AuxDataBlockItem, inst: ItemInstance): string {.impl: "auxdatablockitem_buildDescriptionName".} =
  self.parentBlock.buildDescriptionName(uint8(inst.getAuxValue() and 0xff))

proc destruct(self: AuxDataBlockItem) {.impl: "auxdatablockitem_destruct".} = Item_destruct(self)
