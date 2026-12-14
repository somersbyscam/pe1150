import api

proc construct(self: CraftingOutputContainerController, model: ContainerModel) {.impl: "craftingoutputcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: CraftingOutputContainerController) {.impl: "craftingoutputcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: CraftingOutputContainerController, item: ItemInstance): bool {.impl: "craftingoutputcontainercontroller_isItemAllowed".} =
  false

proc canRemove(self: CraftingOutputContainerController, slot: int32, count: int32): bool {.impl: "craftingoutputcontainercontroller_canRemove".} =
  false
