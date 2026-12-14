import api

proc construct(self: OffhandContainerController, model: ContainerModel) {.impl: "offhandcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: OffhandContainerController) {.impl: "offhandcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: OffhandContainerController, item: ItemInstance): bool {.impl: "offhandcontainercontroller_isItemAllowed".} =
  not item.isNull() and item.isOffhandItem()

proc canSet(self: OffhandContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "offhandcontainercontroller_canSet".} =
  ContainerController_canSet(self, slot, item, placeType)

proc canAdd(self: OffhandContainerController, slot: int32, count: int32): int32 {.impl: "offhandcontainercontroller_canAdd".} =
  let item = self.getItem(slot)
  if item.getMaxStackSize().int32 < item.count.int32 +% count: 1 else: 0
