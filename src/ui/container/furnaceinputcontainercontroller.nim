import api

proc construct(self: FurnaceInputContainerController, model: ContainerModel) {.impl: "furnaceinputcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: FurnaceInputContainerController) {.impl: "furnaceinputcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: FurnaceInputContainerController, item: ItemInstance): bool {.impl: "furnaceinputcontainercontroller_isItemAllowed".} =
  true

proc isItemFiltered(self: FurnaceInputContainerController, item: ItemInstance): bool {.impl: "furnaceinputcontainercontroller_isItemFiltered".} =
  if item.valid and item.item != nil and not item.isNull():
    if FurnaceRecipes.getInstance()[].isFurnaceItem(item):
      return false
  true

proc isFurnaceInputItem(T: typedesc[FurnaceInputContainerController], item: ItemInstance): bool {.impl: "furnaceinputcontainercontroller_isFurnaceInputItem".} =
  if item.valid and item.item != nil and not item.isNull():
    if FurnaceRecipes.getInstance()[].isFurnaceItem(item):
      return true
  false
