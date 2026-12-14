import api
import ui/container/uicontainertypes

proc construct(self: BrewingStandContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "brewingstandcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  self.sentBrewTime = 0
  ContainerManagerModel_setContainerType(self, ContainerType(4))
  BrewingStandContainerManagerModel_init(self)

proc destruct(self: BrewingStandContainerManagerModel) {.impl: "brewingstandcontainermanagermodel_destruct".} =
  ContainerManagerModel_destruct(self)

proc init(self: BrewingStandContainerManagerModel) {.impl: "brewingstandcontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    PotionBrewing.isIngredient(item) or item.isPotionItem()
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9, filter)))
  self.addContainer(createModel(newLevelContainerModel(cenBrewingInput, 1, self.player, 0, betBrewingStand, self.blockPos)))
  self.addContainer(createModel(newLevelContainerModel(cenBrewingResult, 3, self.player, 1, betBrewingStand, self.blockPos)))
  self.modelOf(cenBrewingResult).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onOutputSlotChanged(slot, oldItem, newItem))
  self.modelOf(cenBrewingInput).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onInputSlotChanged(slot, oldItem, newItem))
  let stand = self.getBrewingStandEntity()
  if stand != nil:
    self.player.setContainerData(self, 0, stand.getBrewTime())
    self.player.refreshContainer(self, self.getItems())

proc getBrewingStandEntity(self: BrewingStandContainerManagerModel): BrewingStandBlockEntity {.impl: "brewingstandcontainermanagermodel_getBrewingStandEntity".} =
  let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
  if blockEntity == nil or not blockEntity.isType(betBrewingStand):
    return nil
  BrewingStandBlockEntity(blockEntity)

proc getItems(self: BrewingStandContainerManagerModel): seq[ItemInstance] {.impl: "brewingstandcontainermanagermodel_getItems".} =
  for item in self.modelOf(cenBrewingInput).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenBrewingResult).getItems():
    result.add initItemInstance(item)

proc setSlot(self: BrewingStandContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "brewingstandcontainermanagermodel_setSlot".} =
  if uint32(slot - 1) < 3:
    let model = self.modelOf(cenBrewingResult)
    let old = model.getItem(slot)
    model.networkUpdateItem(slot - 1, old, item)
  elif slot == 0:
    let model = self.modelOf(cenBrewingInput)

    model.networkUpdateItem(0, item, item)

proc getSlot(self: BrewingStandContainerManagerModel, slot: int32): var ItemInstance {.impl: "brewingstandcontainermanagermodel_getSlot".} =
  if uint32(slot - 1) < 3:
    return self.modelOf(cenBrewingResult).getItem(slot - 1)
  if slot == 0:
    return self.modelOf(cenBrewingInput).getItem(0)
  ItemInstance.EMPTY_ITEM

proc setData(self: BrewingStandContainerManagerModel, id: int32, value: int32) {.impl: "brewingstandcontainermanagermodel_setData".} =
  let stand = self.getBrewingStandEntity()
  if stand != nil:
    if id == 0:
      stand.setBrewTime(value)
    stand.setChanged()

proc broadcastChanges(self: BrewingStandContainerManagerModel) {.impl: "brewingstandcontainermanagermodel_broadcastChanges".} =
  let stand = self.getBrewingStandEntity()
  if stand != nil and stand.getBrewTime() != self.sentBrewTime:
    self.player.setContainerData(self, 0, stand.getBrewTime())
    self.sentBrewTime = stand.getBrewTime()

proc isStandValid(self: BrewingStandContainerManagerModel, distance: float32): bool {.impl: "brewingstandcontainermanagermodel_isStandValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  if self.getBrewingStandEntity() == nil:
    return false
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
  not (self.player.distanceSqrToBlockPosCenter(initBlockPos(center)) > distance * distance)

proc getBrewProgress(self: BrewingStandContainerManagerModel, scale: int32): int32 {.impl: "brewingstandcontainermanagermodel_getBrewProgress".} =
  let stand = self.getBrewingStandEntity()
  if stand != nil and stand.getBrewTime() != 0:
    result = ftoi(float32(stand.getBrewTime()) * -0.07'f32 + 28.0'f32)

proc getBubbleProgress(self: BrewingStandContainerManagerModel, scale: int32): int32 {.impl: "brewingstandcontainermanagermodel_getBubbleProgress".} =
  const bubbles = [29'i32, 24, 20, 16, 11, 6, 0]
  let stand = self.getBrewingStandEntity()
  if stand != nil and stand.getBrewTime() != 0:
    let half = stand.getBrewTime() div 2
    result = bubbles[half - (half div 7) * 7]

proc firePotionBrewedEvent(self: BrewingStandContainerManagerModel, item: ItemInstance, count: int32) {.impl: "brewingstandcontainermanagermodel_firePotionBrewedEvent".} =
  MinecraftEventing.fireEventPotionBrewed(self.getPlayer(), item, uint32(count))

proc fireItemAcquiredEvent(self: BrewingStandContainerManagerModel, item: ItemInstance, count: int32) {.impl: "brewingstandcontainermanagermodel_fireItemAcquiredEvent".} =
  MinecraftEventing.fireEventItemAcquired(self.getPlayer(), item, uint32(count), MinecraftEventingAcquisitionMethod(8))

proc onInputSlotChanged(self: BrewingStandContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "brewingstandcontainermanagermodel_onInputSlotChanged".} =
  self.player.slotChanged(self, slot, oldItem, newItem, false)

proc onOutputSlotChanged(self: BrewingStandContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "brewingstandcontainermanagermodel_onOutputSlotChanged".} =
  self.player.slotChanged(self, slot + 1, oldItem, newItem, false)
