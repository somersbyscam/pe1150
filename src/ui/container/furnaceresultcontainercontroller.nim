import api

proc construct(self: FurnaceResultContainerController, model: ContainerModel) {.impl: "furnaceresultcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: FurnaceResultContainerController) {.impl: "furnaceresultcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: FurnaceResultContainerController, item: ItemInstance): bool {.impl: "furnaceresultcontainercontroller_isItemAllowed".} =
  false
