import api

proc construct(self: ArmorContainerController, model: ContainerModel) {.impl: "armorcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: ArmorContainerController) {.impl: "armorcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: ArmorContainerController, item: ItemInstance): bool {.impl: "armorcontainercontroller_isItemAllowed".} =
  item.isWearableItem()

proc canSet(self: ArmorContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "armorcontainercontroller_canSet".} =
  let r = ContainerController_canSet(self, slot, item, placeType)
  if r == 3:
    return 3
  if not (item.valid and item.item != nil and not item.isNull()):
    return r
  if placeType != placeType0 or item.count == 1:
    if ArmorItem.getSlotForItem(item).int32 == slot:
      return r
  3

proc canAdd(self: ArmorContainerController, slot: int32, count: int32): int32 {.impl: "armorcontainercontroller_canAdd".} =
  2
