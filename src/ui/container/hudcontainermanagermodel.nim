import api
import ui/container/uicontainertypes

proc construct(self: HudContainerManagerModel, containerId: ContainerID, player: Player) {.impl: "hudcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  ContainerManagerModel_setContainerType(self, ContainerType(0))
  HudContainerManagerModel_init(self)

proc destruct(self: HudContainerManagerModel) {.impl: "hudcontainermanagermodel_destruct".} =
  self.lastSlots.setLen(0)
  ContainerManagerModel_destruct(self)

proc init(self: HudContainerManagerModel) {.impl: "hudcontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.addContainer(createModel(newHudContainerModel(cenHotbar, self.player)))
  self.addContainer(createModel(newFixedInventoryContainerModel(cenFixedInventory, self.player, 0)))
  self.modelOf(cenFixedInventory).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onFixedInventorySlotChanged(slot, oldItem, newItem))
  let supplies = self.player.getSupplies()
  var i = 0'i32
  while i < supplies.getLinkedSlotsCount():
    self.lastSlots.add initItemInstance(ItemInstance.EMPTY_ITEM)
    inc i

proc getItems(self: HudContainerManagerModel): seq[ItemInstance] {.impl: "hudcontainermanagermodel_getItems".} =
  copyItems(self.modelOf(cenFixedInventory).getItems())

proc getComplexItems(self: HudContainerManagerModel): var seq[ItemInstance] {.impl: "hudcontainermanagermodel_getComplexItems".} =
  self.modelOf(cenFixedInventory).getComplexItems()

proc setSlot(self: HudContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "hudcontainermanagermodel_setSlot".} =
  self.modelOf(cenFixedInventory).setItem(slot, item)

proc getSlot(self: HudContainerManagerModel, slot: int32): var ItemInstance {.impl: "hudcontainermanagermodel_getSlot".} =
  self.modelOf(cenFixedInventory).getItem(slot)

proc setData(self: HudContainerManagerModel, id: int32, value: int32) {.impl: "hudcontainermanagermodel_setData".} =
  discard

proc broadcastChanges(self: HudContainerManagerModel) {.impl: "hudcontainermanagermodel_broadcastChanges".} =
  let supplies = self.player.getSupplies()
  let count = supplies.getLinkedSlotsCount()
  var i = 0'i32
  while i < count:
    let linked = supplies.getLinked(i)
    if not self.lastSlots[i].matches(linked):
      supplies.setContainerChanged(count + i)
      discard self.lastSlots[i].assign(linked)
      return
    inc i

proc setFixedInventorySize(self: HudContainerManagerModel, size: int32) {.impl: "hudcontainermanagermodel_setFixedInventorySize".} =
  let model = self.modelOf(cenFixedInventory)
  if model != nil:
    model.resize(size)

proc getFixedInventorySize(self: HudContainerManagerModel): int32 {.impl: "hudcontainermanagermodel_getFixedInventorySize".} =
  let model = self.modelOf(cenFixedInventory)
  if model != nil:
    return model.getContainerSize()

proc refreshHotbar(self: HudContainerManagerModel) {.impl: "hudcontainermanagermodel_refreshHotbar".} =
  let model = self.modelOf(cenHotbar)
  if model != nil:
    model.containerContentChanged(0)

proc onFixedInventorySlotChanged(self: HudContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "hudcontainermanagermodel_onFixedInventorySlotChanged".} =
  self.player.slotChanged(self, slot, oldItem, newItem, false)
