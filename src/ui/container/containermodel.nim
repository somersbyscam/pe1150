import api

proc resizeItems(items: var seq[ItemInstance], size: int) =
  let old = items.len
  items.setLen(size)
  for i in old ..< items.len:
    items[i] = initItemInstance()

proc construct(self: ContainerModel, enumName: ContainerEnumName, size: int32, offset: int32) {.impl: "containermodel_construct".} =
  self.containerEnumName = enumName
  self.containerOffset = offset
  if size != 0:
    resizeItems(self.items, size)

  self.containerStringName = ContainerModel.ContainerEnumNameMap[enumName]
  self.init()

proc init(self: ContainerModel) {.impl: "containermodel_init".} =
  let size = self.items.len
  self.items.setLen(0)
  resizeItems(self.items, size)

proc destruct(self: ContainerModel) {.impl: "containermodel_destruct".} =
  self.playerNotificationCallback = nil
  self.onContainerChangedCallbacks.setLen(0)
  self.complexItems.setLen(0)
  self.items.setLen(0)

proc postInit(self: ContainerModel) {.impl: "containermodel_postInit".} =
  discard

proc releaseResources(self: ContainerModel) {.impl: "containermodel_releaseResources".} =
  discard

proc containerContentChanged(self: ContainerModel, slot: int32) {.impl: "containermodel_containerContentChanged".} =
  discard

proc registerOnContainerChangedCallback(self: ContainerModel, callback: ContainerItemChangedCallback) {.impl: "containermodel_registerOnContainerChangedCallback".} =
  self.onContainerChangedCallbacks.add callback

proc registerPlayerNotificationCallback(self: ContainerModel, callback: ContainerItemChangedCallback) {.impl: "containermodel_registerPlayerNotificationCallback".} =
  self.playerNotificationCallback = callback

proc getContainerStringName(self: ContainerModel): string {.impl: "containermodel_getContainerStringName".} =
  self.containerStringName

proc getContainerEnumName(self: ContainerModel): ContainerEnumName {.impl: "containermodel_getContainerEnumName".} =
  self.containerEnumName

proc getContainerSize(self: ContainerModel): int32 {.impl: "containermodel_getContainerSize".} =
  self.items.len.int32

proc getFilteredContainerSize(self: ContainerModel): int32 {.impl: "containermodel_getFilteredContainerSize".} =
  self.items.len.int32

proc getContainerOffset(self: ContainerModel): int32 {.impl: "containermodel_getContainerOffset".} =
  self.containerOffset

proc resize(self: ContainerModel, size: int32) {.impl: "containermodel_resize".} =
  if self.items.len != size:
    resizeItems(self.items, size)

proc tick(self: ContainerModel, ticks: int32) {.impl: "containermodel_tick".} =
  discard

proc getItem(self: ContainerModel, slot: int32): var ItemInstance {.impl: "containermodel_getItem".} =
  if slot >= 0 and slot < self.items.len:
    return self.items[slot]
  ItemInstance.EMPTY_ITEM

proc getItems(self: ContainerModel): seq[ItemInstance] {.impl: "containermodel_getItems".} =
  self.items

proc getComplexItems(self: ContainerModel): var seq[ItemInstance] {.impl: "containermodel_getComplexItems".} =
  self.complexItems

proc setItem(self: ContainerModel, slot: int32, item: ItemInstance) {.impl: "containermodel_setItem".} =
  let old = initItemInstance(self.items[slot])
  if not old.matches(item):
    discard self.items[slot].assign(item)
    if self.playerNotificationCallback != nil:
      self.playerNotificationCallback(slot, old, item)
    self.onItemChanged(slot, old, item)

proc notifyPlayer(self: ContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "containermodel_notifyPlayer".} =
  if self.playerNotificationCallback != nil:
    self.playerNotificationCallback(slot, oldItem, newItem)

proc networkUpdateItem(self: ContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "containermodel_networkUpdateItem".} =
  if slot >= 0 and slot < self.items.len:
    if not self.items[slot].matches(newItem):
      discard self.items[slot].assign(newItem)
      self.onItemChanged(slot, oldItem, newItem)

proc getItemCount(self: ContainerModel, itemId: int32): int32 {.impl: "containermodel_getItemCount".} =
  for item in self.items:
    if not item.isNull() and item.getId() == itemId:
      result += item.count.int32

proc isValid(self: ContainerModel): bool {.impl: "containermodel_isValid".} =
  true

proc updateComplexItems(self: ContainerModel) {.impl: "containermodel_updateComplexItems".} =
  discard

proc onItemChanged(self: ContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "containermodel_onItemChanged".} =
  for callback in self.onContainerChangedCallbacks:
    callback(slot, oldItem, newItem)
  self.updateComplexItems()
