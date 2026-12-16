import api
from game/inventory/fillingcontainer import tryDropSlot

proc construct(self: PlayerInventoryProxy, inventory: Inventory) {.impl: "playerinventoryproxy_construct".} =
  let self {.cursor.} = self
  self.selectedSlot = 0
  self.selectedContainerId = ContainerID(0)
  self.inventory = inventory
  self.complexItems = @[]
  self.hudContainerManagerModel.reset()
  construct(self.unk0c)
  self.sizeListener.containerSizeChanged = proc(size: int32) {.closure, raises: [].} = self.containerSizeChanged(size)
  self.contentListener.containerContentChanged = proc(slot: int32) {.closure, raises: [].} = self.containerContentChanged(slot)

proc destruct(self: PlayerInventoryProxy) {.impl: "playerinventoryproxy_destruct".} =
  self.hudContainerManagerModel.reset()
  self.complexItems = @[]
  self.inventory = nil
  destruct(self.unk0c)

proc init(self: PlayerInventoryProxy, model: HudContainerManagerModel) {.impl: "playerinventoryproxy_init".} =
  self.hudContainerManagerModel = weak(model)
  self.inventory.addContentChangeListener(addr self.contentListener)

proc addListener(self: PlayerInventoryProxy, listener: ptr ContainerContentChangeListener) {.impl: "playerinventoryproxy_addListener".} =
  self.inventory.addContentChangeListener(listener)

proc removeListener(self: PlayerInventoryProxy, listener: ptr ContainerContentChangeListener) {.impl: "playerinventoryproxy_removeListener".} =
  self.inventory.removeContentChangeListener(listener)

proc setContainerChanged(self: PlayerInventoryProxy, slot: int32) {.impl: "playerinventoryproxy_setContainerChanged".} =
  self.inventory.setContainerChanged(slot)

proc containerSizeChanged(self: PlayerInventoryProxy, size: int32) {.impl: "playerinventoryproxy_containerSizeChanged".} =
  if size == 0 and self.selectedContainerId.int32 == 123:
    if Inventory.getSelectionSize() > 0:
      self.selectedSlot = 0
      self.selectedContainerId = ContainerID(0)

proc selectSlot(self: PlayerInventoryProxy, slot: int32, containerId: ContainerID) {.impl: "playerinventoryproxy_selectSlot".} =
  var size: int32
  if containerId.int32 == 123:
    size = self.hudContainerManagerModel.lock().getFixedInventorySize()
  else:
    size = Inventory.getSelectionSize()
  if slot > -1 and slot < size:
    self.selectedSlot = slot
    self.selectedContainerId = containerId

proc containerContentChanged(self: PlayerInventoryProxy, slot: int32) {.impl: "playerinventoryproxy_containerContentChanged".} =
  self.complexItems = self.inventory.getComplexItems()

proc linkSlot(self: PlayerInventoryProxy, slot: int32, inventorySlot: int32): bool {.impl: "playerinventoryproxy_linkSlot".} =
  self.inventory.linkSlot(slot, inventorySlot)

proc unlinkSlot(self: PlayerInventoryProxy, slot: int32) {.impl: "playerinventoryproxy_unlinkSlot".} =
  self.inventory.unlinkSlot(slot)

proc linkEmptySlot(self: PlayerInventoryProxy, slot: int32): bool {.impl: "playerinventoryproxy_linkEmptySlot".} =
  self.inventory.linkEmptySlot(slot)

proc getLinked(self: PlayerInventoryProxy, slot: int32): var ItemInstance {.impl: "playerinventoryproxy_getLinked".} =
  self.inventory.getLinked(slot)

proc getLinkedSlot(self: PlayerInventoryProxy, slot: int32): int32 {.impl: "playerinventoryproxy_getLinkedSlot".} =
  self.inventory.getLinkedSlot(slot)

proc getLinkedSlotForItem(self: PlayerInventoryProxy, slot: int32): int32 {.impl: "playerinventoryproxy_getLinkedSlotForItem".} =
  self.inventory.getLinkedSlotForItem(slot)

proc getLinkedSlotForExactItem(self: PlayerInventoryProxy, item: ItemInstance): int32 {.impl: "playerinventoryproxy_getLinkedSlotForExactItem".} =
  self.inventory.getLinkedSlotForExactItem(item)

proc getLinkedSlots(self: PlayerInventoryProxy): var seq[int32] {.impl: "playerinventoryproxy_getLinkedSlots".} =
  self.inventory.linkedSlots

proc getLinkedSlotsCount(self: PlayerInventoryProxy): int32 {.impl: "playerinventoryproxy_getLinkedSlotsCount".} =
  self.inventory.getLinkedSlotsCount()

proc add(self: PlayerInventoryProxy, item: var ItemInstance, linkEmptySlot: bool): bool {.impl: "playerinventoryproxy_add".} =
  self.inventory.add(item, linkEmptySlot)

proc canAdd(self: PlayerInventoryProxy, item: ItemInstance): bool {.impl: "playerinventoryproxy_canAdd".} =
  self.inventory.canAdd(item)

proc getSlotWithItem(self: PlayerInventoryProxy, item: ItemInstance, checkAux: bool, checkData: bool): int32 {.impl: "playerinventoryproxy_getSlotWithItem".} =
  self.inventory.getSlotWithItem(item, checkAux, checkData)

proc moveToSelectionSlot(self: PlayerInventoryProxy, slot: int32, inventorySlot: int32): bool {.impl: "playerinventoryproxy_moveToSelectionSlot".} =
  self.inventory.moveToSelectionSlot(slot, inventorySlot)

proc getEmptySlotsCount(self: PlayerInventoryProxy): int32 {.impl: "playerinventoryproxy_getEmptySlotsCount".} =
  self.inventory.getEmptySlotsCount()

proc getSlots(self: PlayerInventoryProxy): seq[ptr ItemInstance] {.impl: "playerinventoryproxy_getSlots".} =
  self.inventory.getSlots()

proc getComplexItems(self: PlayerInventoryProxy, containerId: ContainerID): var seq[ItemInstance] {.impl: "playerinventoryproxy_getComplexItems".} =
  if containerId.int32 == 123:
    return self.hudContainerManagerModel.lock().getComplexItems()
  self.complexItems

proc getHudContainer(self: PlayerInventoryProxy): HudContainerManagerModel {.impl: "playerinventoryproxy_getHudContainer".} =
  self.hudContainerManagerModel.lock()

proc getSlotCopies(self: PlayerInventoryProxy, containerId: ContainerID): seq[ItemInstance] {.impl: "playerinventoryproxy_getSlotCopies".} =
  if containerId.int32 == 123:
    return self.hudContainerManagerModel.lock().getItems()
  self.inventory.getSlotCopies()

proc setContainerSize(self: PlayerInventoryProxy, size: int32, containerId: ContainerID) {.impl: "playerinventoryproxy_setContainerSize".} =
  if containerId.int32 == 123:
    if size == 0 and self.selectedContainerId.int32 == 123 and Inventory.getSelectionSize() > 0:
      self.selectedSlot = 0
      self.selectedContainerId = ContainerID(0)
    self.hudContainerManagerModel.lock().setFixedInventorySize(size)
  else:
    self.inventory.setContainerSize(size)

proc getContainerSize(self: PlayerInventoryProxy, containerId: ContainerID): int32 {.impl: "playerinventoryproxy_getContainerSize".} =
  if containerId.int32 == 123:
    return self.hudContainerManagerModel.lock().getFixedInventorySize()
  self.inventory.getContainerSize()

proc getItemCount(self: PlayerInventoryProxy, id: int32, aux: int32): int32 {.impl: "playerinventoryproxy_getItemCount".} =
  self.inventory.getItemCount(id, aux)

proc hasResource(self: PlayerInventoryProxy, id: int32): bool {.impl: "playerinventoryproxy_hasResource".} =
  if self.hasFixedInventoryResource(id):
    return true
  self.inventory.hasResource(id)

proc hasFixedInventoryResource(self: PlayerInventoryProxy, id: int32): bool {.impl: "playerinventoryproxy_hasFixedInventoryResource".} =
  let items = self.hudContainerManagerModel.lock().getItems()
  for it in items:
    if it.getId() == id:
      return true
  false

proc getAndRemoveResource(self: PlayerInventoryProxy, item: var ItemInstance, requireExactAux: bool): bool {.impl: "playerinventoryproxy_getAndRemoveResource".} =
  self.inventory.getAndRemoveResource(item, requireExactAux)

proc removeResource(self: PlayerInventoryProxy, id: int32): bool {.impl: "playerinventoryproxy_removeResource".} =
  if self.hasFixedInventoryResource(id):
    return true
  self.inventory.removeResource(id)

proc removeResource(self: PlayerInventoryProxy, item: ItemInstance): bool {.impl: "playerinventoryproxy_removeResourceV2".} =
  self.inventory.removeResource(item)

proc removeResource(self: PlayerInventoryProxy, item: ItemInstance, requireExactAux: bool, maxCount: int32): int32 {.impl: "playerinventoryproxy_removeResourceV3".} =
  self.inventory.removeResource(item, requireExactAux, maxCount)

proc swapSlots(self: PlayerInventoryProxy, a: int32, b: int32) {.impl: "playerinventoryproxy_swapSlots".} =
  self.inventory.swapSlots(a, b)

proc clearSlot(self: PlayerInventoryProxy, slot: int32, containerId: ContainerID) {.impl: "playerinventoryproxy_clearSlot".} =
  if containerId.int32 == 0:
    self.inventory.clearSlot(slot)

proc clearInventory(self: PlayerInventoryProxy, resizeTo: int32): int32 {.impl: "playerinventoryproxy_clearInventory".} =
  self.inventory.clearInventory(resizeTo)

proc clearInventoryWithDefault(self: PlayerInventoryProxy, unused: bool) {.impl: "playerinventoryproxy_clearInventoryWithDefault".} =
  self.inventory.clearInventoryWithDefault(unused)

proc replaceSlot(self: PlayerInventoryProxy, slot: int32, item: ItemInstance) {.impl: "playerinventoryproxy_replaceSlot".} =
  self.inventory.replaceSlot(slot, item)

proc load(self: PlayerInventoryProxy, list: ListTag) {.impl: "playerinventoryproxy_load".} =
  self.inventory.load(list)

proc save(self: PlayerInventoryProxy): ListTag {.impl: "playerinventoryproxy_save".} =
  self.inventory.save()

proc dropSlot(self: PlayerInventoryProxy, slot: int32, onlyClearContainer: bool, dropAll: bool, containerId: ContainerID, randomly: bool): bool {.impl: "playerinventoryproxy_dropSlot".} =
  if containerId.int32 != 0:
    return false
  let it = self.inventory.getItem(slot)
  if not it.valid or it.item == nil or it.isNull():
    return false
  self.inventory.tryDropSlot(slot, onlyClearContainer, dropAll, randomly)

proc dropAll(self: PlayerInventoryProxy, onlyClearContainer: bool) {.impl: "playerinventoryproxy_dropAll".} =
  self.inventory.dropAll(onlyClearContainer)

proc tick(self: PlayerInventoryProxy) {.impl: "playerinventoryproxy_tick".} =
  if self.selectedContainerId.int32 == 123:
    ContainerManagerModel(self.hudContainerManagerModel.lock()).tick(self.selectedSlot)
  else:
    self.inventory.tick(self.selectedSlot)

proc setItem(self: PlayerInventoryProxy, slot: int32, item: ItemInstance, containerId: ContainerID) {.impl: "playerinventoryproxy_setItem".} =
  if containerId.int32 == 123:
    self.hudContainerManagerModel.lock().setSlot(slot, item)
  else:
    self.inventory.setItem(slot, item)

proc getItem(self: PlayerInventoryProxy, slot: int32, containerId: ContainerID): var ItemInstance {.impl: "playerinventoryproxy_getItem".} =
  if containerId.int32 == 123:
    return ItemInstance.EMPTY_ITEM
  self.inventory.getItem(slot)

proc removeItem(self: PlayerInventoryProxy, slot: int32, count: int32, containerId: ContainerID) {.impl: "playerinventoryproxy_removeItem".} =
  if containerId.int32 != 123:
    self.inventory.removeItem(slot, count)

proc getHudContainerManagerModel(self: PlayerInventoryProxy): WeakRef[HudContainerManagerModel] {.impl: "playerinventoryproxy_getHudContainerManagerModel".} =
  self.hudContainerManagerModel

proc getInventoryContainer(self: PlayerInventoryProxy): Inventory {.impl: "playerinventoryproxy_getInventoryContainer".} =
  self.inventory

proc getCurrentSlotCount(self: PlayerInventoryProxy): int32 {.impl: "playerinventoryproxy_getCurrentSlotCount".} =
  if self.selectedContainerId.int32 == 123:
    return self.hudContainerManagerModel.lock().getFixedInventorySize()
  self.inventory.getLinkedSlotsCount()

proc getSelectedSlot(self: PlayerInventoryProxy): PlayerInventorySlot {.impl: "playerinventoryproxy_getSelectedSlot".} =
  PlayerInventorySlot(containerId: self.selectedContainerId, slot: self.selectedSlot)

proc getSelectedContainerId(self: PlayerInventoryProxy): ContainerID {.impl: "playerinventoryproxy_getSelectedContainerId".} =
  self.selectedContainerId

proc moveToSelectedSlot(self: PlayerInventoryProxy, inventorySlot: int32, containerId: ContainerID): bool {.impl: "playerinventoryproxy_moveToSelectedSlot".} =
  self.inventory.linkSlot(self.selectedSlot, inventorySlot)

proc getSelectedItem(self: PlayerInventoryProxy): ptr ItemInstance {.impl: "playerinventoryproxy_getSelectedItem".} =
  if self.selectedContainerId.int32 == 123:
    discard self.unk0c.assign(self.hudContainerManagerModel.lock().getSlot(self.selectedSlot))
    return addr self.unk0c
  addr self.inventory.getLinked(self.selectedSlot)

proc setSelectedItem(self: PlayerInventoryProxy, item: ItemInstance) {.impl: "playerinventoryproxy_setSelectedItem".} =
  if self.selectedContainerId.int32 != 123:
    let linked = self.inventory.getLinkedSlot(self.selectedSlot)
    if self.inventory.getLinkedSlotsCount() <= linked and linked < self.inventory.getContainerSize():
      self.inventory.setItem(linked, item)

proc selectFixedInventorySlot(self: PlayerInventoryProxy, slot: int32) {.impl: "playerinventoryproxy_selectFixedInventorySlot".} =
  self.selectedContainerId = ContainerID(123)
  self.selectedSlot = slot

proc getFixedInventorySlotCount(self: PlayerInventoryProxy): int32 {.impl: "playerinventoryproxy_getFixedInventorySlotCount".} =
  self.hudContainerManagerModel.lock().getFixedInventorySize()

proc getAllContainerIds(self: PlayerInventoryProxy): seq[ContainerID] {.impl: "playerinventoryproxy_getAllContainerIds".} =
  @[ContainerID(0), ContainerID(123)]
