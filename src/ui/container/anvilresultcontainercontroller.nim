import api

proc construct(self: AnvilResultContainerController, model: ContainerModel) {.impl: "anvilresultcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: AnvilResultContainerController) {.impl: "anvilresultcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: AnvilResultContainerController, item: ItemInstance): bool {.impl: "anvilresultcontainercontroller_isItemAllowed".} =
  false
