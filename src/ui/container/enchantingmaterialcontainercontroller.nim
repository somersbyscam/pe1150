import api

proc construct(self: EnchantingMaterialContainerController, model: ContainerModel) {.impl: "enchantingmaterialcontainercontroller_construct".} =
  construct(ContainerController(self), model, true)

proc destruct(self: EnchantingMaterialContainerController) {.impl: "enchantingmaterialcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: EnchantingMaterialContainerController, item: ItemInstance): bool {.impl: "enchantingmaterialcontainercontroller_isItemAllowed".} =
  if item.valid and item.item != nil and not item.isNull():
    if item.getId() == int32(Item.mDye_powder.id):
      return cast[int16](item.getAuxValue()) == 4
  false

proc isEnchantMaterialItem(T: typedesc[EnchantingMaterialContainerController], item: ItemInstance): bool {.impl: "enchantingmaterialcontainercontroller_isEnchantMaterialItem".} =
  if item.valid and item.item != nil and not item.isNull():
    if item.getId() == int32(Item.mDye_powder.id):
      return cast[int16](item.getAuxValue()) == 4
  false
