import api
import ui/container/uicontainertypes

proc shortAux(item: ItemInstance): int32 =
  int32(cast[int16](item.getAuxValue()))

proc construct(self: FurnaceContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos) {.impl: "furnacecontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  self.outputId = 0
  ContainerManagerModel_setContainerType(self, ContainerType(2))
  FurnaceContainerManagerModel_init(self)

proc destruct(self: FurnaceContainerManagerModel) {.impl: "furnacecontainermanagermodel_destruct".} =
  ContainerManagerModel_destruct(self)

proc init(self: FurnaceContainerManagerModel) {.impl: "furnacecontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  let filter = proc (item: ItemInstance): bool {.closure, raises: [].} =
    FurnaceInputContainerController.isFurnaceInputItem(item) or
      FurnaceFuelContainerController.isFurnaceFuelItem(item) or
      FurnaceFuelContainerController.isBucket(item)
  self.addContainer(createModel(newFilteredInventoryContainerModel(cenCombinedHotbarAndInventory, 36, self.player, 9, filter)))
  self.addContainer(createModel(newLevelContainerModel(cenFurnaceIngredient, 1, self.player, 0, betFurnace, self.blockPos)))
  self.addContainer(createModel(newLevelContainerModel(cenFurnaceFuel, 1, self.player, 1, betFurnace, self.blockPos)))
  self.addContainer(createModel(newLevelContainerModel(cenFurnaceOutput, 1, self.player, 2, betFurnace, self.blockPos)))
  self.modelOf(cenFurnaceIngredient).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onFurnaceIngredientSlotChanged(slot, oldItem, newItem))
  self.modelOf(cenFurnaceFuel).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onFurnaceFuelSlotChanged(slot, oldItem, newItem))
  self.modelOf(cenFurnaceOutput).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onFurnaceResultSlotChanged(slot, oldItem, newItem))
  let furnace = self.getFurnaceEntity()
  if furnace != nil:
    self.player.setContainerData(self, 0, furnace.getTickCount())
    self.player.setContainerData(self, 1, furnace.getLitTime())
    self.player.setContainerData(self, 2, furnace.getLitDuration())
    if furnace.getLastFuelSource().item == nil:
      self.player.setContainerData(self, 3, 0)
      self.player.setContainerData(self, 4, 0)
    else:
      let fuel = addr furnace.getLastFuelSource()
      self.player.setContainerData(self, 3, fuel[].getId())
      self.player.setContainerData(self, 4, fuel[].shortAux())
    self.player.refreshContainer(self, self.getItems())
  if not self.player.getLevel().isClientSide():
    self.updateResultSlotInfo()

proc getFurnaceEntity(self: FurnaceContainerManagerModel): FurnaceBlockEntity {.impl: "furnacecontainermanagermodel_getFurnaceEntity".} =
  let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
  if blockEntity == nil or not blockEntity.isType(betFurnace):
    return nil
  FurnaceBlockEntity(blockEntity)

proc updateResultSlotInfo(self: FurnaceContainerManagerModel) {.impl: "furnacecontainermanagermodel_updateResultSlotInfo".} =
  let input = self.getSlot(0)
  let output = self.getSlot(2)
  if present(output):
    self.outputName = output.getName()
  elif present(input):
    let res = FurnaceRecipes.getInstance()[].getResult(input)
    if not res.isNull():
      self.outputName = res.getName()
      self.outputId = (res.getId() shl 16) or res.getAuxValue()
    else:
      self.outputName = ""
      self.outputId = 0
    return
  else:
    self.outputName = ""
  self.outputId = 0

proc getItems(self: FurnaceContainerManagerModel): seq[ItemInstance] {.impl: "furnacecontainermanagermodel_getItems".} =
  for item in self.modelOf(cenFurnaceIngredient).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenFurnaceFuel).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenFurnaceOutput).getItems():
    result.add initItemInstance(item)

proc setSlot(self: FurnaceContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "furnacecontainermanagermodel_setSlot".} =
  var name: ContainerEnumName
  case slot
  of 0: name = cenFurnaceIngredient
  of 1: name = cenFurnaceFuel
  of 2: name = cenFurnaceOutput
  else: return
  let model = self.modelOf(name)

  model.networkUpdateItem(0, item, item)
  self.updateResultSlotInfo()

proc getSlot(self: FurnaceContainerManagerModel, slot: int32): var ItemInstance {.impl: "furnacecontainermanagermodel_getSlot".} =
  case slot
  of 0: return self.modelOf(cenFurnaceIngredient).getItem(0)
  of 1: return self.modelOf(cenFurnaceFuel).getItem(0)
  of 2: return self.modelOf(cenFurnaceOutput).getItem(0)
  else: return ItemInstance.EMPTY_ITEM

proc setData(self: FurnaceContainerManagerModel, id: int32, value: int32) {.impl: "furnacecontainermanagermodel_setData".} =
  let furnace = self.getFurnaceEntity()
  if furnace == nil:
    return
  case id
  of 0: furnace.setTickCount(value)
  of 1: furnace.setLitTime(value)
  of 2: furnace.setLitDuration(value)
  of 3:
    if value < 1:
      furnace.lastFuelSource = initItemInstance()
    else:
      furnace.lastFuelSource = initItemInstance(value, 1, furnace.lastFuelSource.shortAux())
  of 4: furnace.lastFuelSource.setAuxValue(cast[int16](value))
  else: return
  furnace.setChanged()

proc broadcastChanges(self: FurnaceContainerManagerModel) {.impl: "furnacecontainermanagermodel_broadcastChanges".} =
  let furnace = self.getFurnaceEntity()
  if furnace == nil:
    return
  if furnace.getTickCount() != self.sentTickCount:
    self.player.setContainerData(self, 0, furnace.getTickCount())
    self.sentTickCount = furnace.getTickCount()
  if furnace.getLitTime() != self.sentLitTime:
    self.player.setContainerData(self, 1, furnace.getLitTime())
    self.sentLitTime = furnace.getLitTime()
  if furnace.getLitDuration() != self.sentLitDuration:
    self.player.setContainerData(self, 2, furnace.getLitDuration())
    self.sentLitDuration = furnace.getLitDuration()
  let fuel = addr furnace.getLastFuelSource()
  if fuel[].item != nil:
    if fuel[].getId() != self.sentFuelId:
      self.player.setContainerData(self, 3, fuel[].getId())
      self.sentLitDuration = fuel[].getId()
    if fuel[].shortAux() != self.sentFuelAux:
      self.player.setContainerData(self, 4, fuel[].shortAux())
      self.sentLitDuration = fuel[].shortAux()
  let input = furnace.getItem(0)
  if present(input):
    if input.getId() != self.sentInputId:
      self.sentInputId = input.getId()
    if input.shortAux() != self.sentInputAux:
      self.sentInputAux = input.shortAux()

proc getBurnProgress(self: FurnaceContainerManagerModel, scale: int32): int32 {.impl: "furnacecontainermanagermodel_getBurnProgress".} =
  let furnace = self.getFurnaceEntity()
  if furnace == nil:
    return 0
  furnace.getBurnProgress(scale)

proc getLitProgress(self: FurnaceContainerManagerModel, scale: int32): int32 {.impl: "furnacecontainermanagermodel_getLitProgress".} =
  let furnace = self.getFurnaceEntity()
  if furnace == nil:
    return 0
  furnace.getLitProgress(scale)

proc isFurnaceValid(self: FurnaceContainerManagerModel, distance: float32): bool {.impl: "furnacecontainermanagermodel_isFurnaceValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  if self.getFurnaceEntity() == nil:
    return false
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
  not (self.player.distanceSqrToBlockPosCenter(initBlockPos(center)) > distance * distance)

proc getLastFuelSource(self: FurnaceContainerManagerModel): ItemInstance {.impl: "furnacecontainermanagermodel_getLastFuelSource".} =
  let furnace = self.getFurnaceEntity()
  if furnace == nil:
    return initItemInstance()
  initItemInstance(furnace.getLastFuelSource())

proc fireItemSmeltedEvent(self: FurnaceContainerManagerModel, item: ItemInstance, fuel: ItemInstance) {.impl: "furnacecontainermanagermodel_fireItemSmeltedEvent".} =
  MinecraftEventing.fireEventItemSmelted(self.getPlayer(), item, fuel)

proc fireItemAcquiredEvent(self: FurnaceContainerManagerModel, item: ItemInstance, count: int32) {.impl: "furnacecontainermanagermodel_fireItemAcquiredEvent".} =
  MinecraftEventing.fireEventItemAcquired(self.getPlayer(), item, uint32(count), MinecraftEventingAcquisitionMethod(7))

proc getOutputName(self: FurnaceContainerManagerModel): string {.impl: "furnacecontainermanagermodel_getOutputName".} =
  self.outputName

proc getOutputId(self: FurnaceContainerManagerModel): int32 {.impl: "furnacecontainermanagermodel_getOutputId".} =
  self.outputId

proc onFurnaceIngredientSlotChanged(self: FurnaceContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "furnacecontainermanagermodel_onFurnaceIngredientSlotChanged".} =
  self.player.slotChanged(self, 0, oldItem, newItem, false)
  self.updateResultSlotInfo()

proc onFurnaceFuelSlotChanged(self: FurnaceContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "furnacecontainermanagermodel_onFurnaceFuelSlotChanged".} =
  self.player.slotChanged(self, 1, oldItem, newItem, false)
  self.updateResultSlotInfo()

proc onFurnaceResultSlotChanged(self: FurnaceContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "furnacecontainermanagermodel_onFurnaceResultSlotChanged".} =
  self.player.slotChanged(self, 2, oldItem, newItem, false)
  self.updateResultSlotInfo()
