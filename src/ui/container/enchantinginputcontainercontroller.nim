import api

proc construct(self: EnchantingInputContainerController, model: ContainerModel) {.impl: "enchantinginputcontainercontroller_construct".} =
  construct(ContainerController(self), model, true)

proc destruct(self: EnchantingInputContainerController) {.impl: "enchantinginputcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: EnchantingInputContainerController, item: ItemInstance): bool {.impl: "enchantinginputcontainercontroller_isItemAllowed".} =
  true

proc isItemFiltered(self: EnchantingInputContainerController, item: ItemInstance): bool {.impl: "enchantinginputcontainercontroller_isItemFiltered".} =
  if item.valid and item.item != nil and not item.isNull():
    if item.getEnchantValue() > 0:
      return item.isEnchanted()
  true

proc isEnchantingInputItem(T: typedesc[EnchantingInputContainerController], item: ItemInstance): bool {.impl: "enchantinginputcontainercontroller_isEnchantingInputItem".} =
  item.valid and item.item != nil and not item.isNull() and item.getEnchantValue() > 0

proc canSet(self: EnchantingInputContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "enchantinginputcontainercontroller_canSet".} =
  result = ContainerController_canSet(self, slot, item, placeType)
  if item.valid and item.item != nil and not item.isNull():
    if placeType == placeType0 and item.count != 1:
      result = 3

proc canAdd(self: EnchantingInputContainerController, slot: int32, count: int32): int32 {.impl: "enchantinginputcontainercontroller_canAdd".} =
  2
