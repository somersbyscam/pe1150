import api
import ui/container/uicontainertypes

proc construct(self: HopperContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "hoppercontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, BlockEntityType(0xf))
  ContainerManagerModel_setContainerType(self, ContainerType(8))
  HopperContainerManagerModel_init(self)

proc construct(self: HopperContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "hoppercontainermanagermodel_constructV2".} =
  construct(LevelContainerManagerModel(self), containerId, player, entityId)
  ContainerManagerModel_setContainerType(self, ContainerType(8))
  HopperContainerManagerModel_init(self)

proc destruct(self: HopperContainerManagerModel) {.impl: "hoppercontainermanagermodel_destruct".} =
  LevelContainerManagerModel_destruct(self)

proc init(self: HopperContainerManagerModel) {.impl: "hoppercontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9)))
  let container = self.getContainer()
  if container != nil:
    let size = container.getContainerSize()
    if self.getEntityUniqueID().id == -1:
      self.addContainer(createModel(newLevelContainerModel(cenLevelEntity, size, self.player, 0, betHopper, self.getBlockPos())))
    else:
      self.addContainer(createModel(newLevelContainerModel(cenLevelEntity, size, self.player, 0, self.getEntityUniqueID())))
  LevelContainerManagerModel_init(self)
