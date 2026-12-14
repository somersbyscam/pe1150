import api
import ui/container/uicontainertypes

proc construct(self: DispenserContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "dispensercontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, BlockEntityType(0xd))
  ContainerManagerModel_setContainerType(self, ContainerType(6))
  DispenserContainerManagerModel_init(self)

proc destruct(self: DispenserContainerManagerModel) {.impl: "dispensercontainermanagermodel_destruct".} =
  LevelContainerManagerModel_destruct(self)

proc init(self: DispenserContainerManagerModel) {.impl: "dispensercontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9)))
  let container = self.getContainer()
  if container != nil:
    let size = container.getContainerSize()
    self.addContainer(createModel(newLevelContainerModel(cenLevelEntity, size, self.player, 0, betDispenser, self.getBlockPos())))
  LevelContainerManagerModel_init(self)
