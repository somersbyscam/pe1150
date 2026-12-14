import api

proc construct(self: BrewingStandInputContainerController, model: ContainerModel) {.impl: "brewingstandinputcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: BrewingStandInputContainerController) {.impl: "brewingstandinputcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: BrewingStandInputContainerController, item: ItemInstance): bool {.impl: "brewingstandinputcontainercontroller_isItemAllowed".} =
  PotionBrewing.isIngredient(item)
