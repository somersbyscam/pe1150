import api
import ui/container/uicontainertypes

proc construct(self: DropperContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "droppercontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, BlockEntityType(0xe))
  ContainerManagerModel_setContainerType(self, ContainerType(7))
  DropperContainerManagerModel_init(self)

proc destruct(self: DropperContainerManagerModel) {.impl: "droppercontainermanagermodel_destruct".} =
  LevelContainerManagerModel_destruct(self)

proc init(self: DropperContainerManagerModel) {.impl: "droppercontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9)))
  let container = self.getContainer()
  if container != nil:
    let size = container.getContainerSize()
    self.addContainer(createModel(newLevelContainerModel(cenLevelEntity, size, self.player, 0, betDropper, self.getBlockPos())))
  LevelContainerManagerModel_init(self)
