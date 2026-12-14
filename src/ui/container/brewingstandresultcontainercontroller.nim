import api

proc construct(self: BrewingStandResultContainerController, model: ContainerModel) {.impl: "brewingstandresultcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: BrewingStandResultContainerController) {.impl: "brewingstandresultcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: BrewingStandResultContainerController, item: ItemInstance): bool {.impl: "brewingstandresultcontainercontroller_isItemAllowed".} =
  not (item.valid and item.item != nil and not item.isNull()) or item.isPotionItem()
