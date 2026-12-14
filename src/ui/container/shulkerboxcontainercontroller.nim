import api

proc construct(self: ShulkerBoxContainerController, model: ContainerModel) {.impl: "shulkerboxcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: ShulkerBoxContainerController) {.impl: "shulkerboxcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: ShulkerBoxContainerController, item: ItemInstance): bool {.impl: "shulkerboxcontainercontroller_isItemAllowed".} =
  item.getId() != int32(Block.mShulkerBox.blockId.value)
