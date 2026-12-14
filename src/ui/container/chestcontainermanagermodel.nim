import api
import ui/container/uicontainertypes

proc disposeChestModel(owner: pointer) {.nimcall, raises: [], gcsafe.} =
  {.cast(gcsafe).}:
    ChestContainerManagerModel_destruct(cast[ChestContainerManagerModel](owner))

proc construct(self: ChestContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos, blockEntityType: BlockEntityType) {.impl: "chestcontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, pos, blockEntityType)
  self.chestLink = ReleaseLink(owner: cast[pointer](self), release: disposeChestModel)
  self.chestBlockEntityType = blockEntityType
  ContainerManagerModel_setContainerType(self, ContainerType(0))
  ChestContainerManagerModel_init(self)

proc construct(self: ChestContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "chestcontainermanagermodel_constructV2".} =
  construct(LevelContainerManagerModel(self), containerId, player, entityId)
  self.chestLink = ReleaseLink(owner: cast[pointer](self), release: disposeChestModel)
  ContainerManagerModel_setContainerType(self, ContainerType(0))
  ChestContainerManagerModel_init(self)

proc destruct(self: ChestContainerManagerModel) {.impl: "chestcontainermanagermodel_destruct".} =
  self.chestLink.owner = nil
  let container = self.getContainer()
  if container != nil:
    container.stopOpen(self.player)
  LevelContainerManagerModel_destruct(self)

proc init(self: ChestContainerManagerModel) {.impl: "chestcontainermanagermodel_init".} =
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9)))
  let container = self.getContainer()
  if container != nil:
    let size = container.getContainerSize()
    var name = cenLevelEntity
    if self.chestBlockEntityType == betShulkerBox:
      name = cenContainer26
    if self.getEntityUniqueID().id == -1:
      self.addContainer(createModel(newLevelContainerModel(name, size, self.player, 0, self.chestBlockEntityType, self.getBlockPos())))
    else:
      self.addContainer(createModel(newLevelContainerModel(name, size, self.player, 0, self.getEntityUniqueID())))
  LevelContainerManagerModel_init(self)

proc closeContainer(self: ChestContainerManagerModel) {.impl: "chestcontainermanagermodel_closeContainer".} =
  discard

proc fireFullCobbleStoneEvent(self: ChestContainerManagerModel) {.impl: "chestcontainermanagermodel_fireFullCobbleStoneEvent".} =
  MinecraftEventing.fireEventAwardAchievement(self.getPlayer(), MinecraftEventingAchievementIds(7))

proc fireItemAcquiredEvent(self: ChestContainerManagerModel, item: ItemInstance, count: int32) {.impl: "chestcontainermanagermodel_fireItemAcquiredEvent".} =
  MinecraftEventing.fireEventItemAcquired(self.getPlayer(), item, uint32(count), MinecraftEventingAcquisitionMethod(3))

proc isValid(self: ChestContainerManagerModel, distance: float32): bool {.impl: "chestcontainermanagermodel_isValid".} =
  if not LevelContainerManagerModel_isValid(self, distance):
    return false
  let container = self.getContainer()
  if container == nil:
    return false
  container.getContainerSize() == self.modelOf(cenLevelEntity).getContainerSize()
