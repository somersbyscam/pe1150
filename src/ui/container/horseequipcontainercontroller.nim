import api

proc construct(self: HorseEquipContainerController, model: ContainerModel) {.impl: "horseequipcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: HorseEquipContainerController) {.impl: "horseequipcontainercontroller_destruct".} =
  self.armorItems.setLen(0)
  self.saddleItems.setLen(0)
  ContainerController_destruct(self)

proc canSet(self: HorseEquipContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "horseequipcontainercontroller_canSet".} =
  let r = ContainerController_canSet(self, slot, item, placeType)
  if r == 3:
    return 3
  if not (item.valid and item.item != nil and not item.isNull()):
    return r
  if placeType != placeType0 or item.count == 1:
    let index = slot + (if self.saddleItems.len == 0: 1 else: 0)
    let id = item.getId()
    var found = false
    if index == 1:
      for candidate in self.armorItems:
        if candidate.getId() == id:
          found = true
    elif index == 0:
      for candidate in self.saddleItems:
        if candidate.getId() == id:
          found = true
    else:
      return r
    if found:
      return r
  3

proc setArmorItems(self: HorseEquipContainerController, items: seq[ItemInstance]) {.impl: "horseequipcontainercontroller_setArmorItems".} =
  self.armorItems = copyItems(items)

proc setSaddleItems(self: HorseEquipContainerController, items: seq[ItemInstance]) {.impl: "horseequipcontainercontroller_setSaddleItems".} =
  self.saddleItems = copyItems(items)

proc canAdd(self: HorseEquipContainerController, slot: int32, count: int32): int32 {.impl: "horseequipcontainercontroller_canAdd".} =
  2
