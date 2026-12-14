import api

proc getItemType(self: ItemGroup): ItemInstance {.impl: "itemgroup_getItemType".} =
  if not self.item.valid or self.item.item == nil or self.item.isNull():
    return initItemInstance(ItemInstance.EMPTY_ITEM)
  result = initItemInstance(self.item)
  result.count = uint8(result.getMaxStackSize() != 0)
