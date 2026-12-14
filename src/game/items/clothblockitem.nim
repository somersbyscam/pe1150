import api

proc destruct(self: ClothBlockItem) {.impl: "clothblockitem_destruct".} = Item_destruct(self)

proc getLevelDataForAuxValue(self: ClothBlockItem, aux: int32): int32 {.impl: "clothblockitem_getLevelDataForAuxValue".} = aux

proc buildDescriptionName(self: ClothBlockItem, inst: ItemInstance): string {.impl: "clothblockitem_buildDescriptionName".} =
  let key = "tile" & self.descriptionId.substr(4)
  let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  I18n.get(key & "." & DyePowderItem.COLOR_DESCS[ClothBlock.getBlockDataForItemAuxValue(aux)] & ".name")
