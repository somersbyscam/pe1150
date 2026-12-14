import api
import ui/container/uicontainertypes

proc construct(self: FixedInventoryContainerModel, enumName: ContainerEnumName, player: Player, offset: int32) {.impl: "fixedinventorycontainermodel_construct".} =
  construct(FilteredInventoryContainerModel(self), enumName, 0, player, offset, proc (item: ItemInstance): bool {.closure, raises: [].} =
    item.valid and item.item != nil and not item.isNull())
  self.isClientSide = self.player.getLevel().isClientSide()

proc destruct(self: FixedInventoryContainerModel) {.impl: "fixedinventorycontainermodel_destruct".} =
  FilteredInventoryContainerModel_destruct(self)

proc releaseResources(self: FixedInventoryContainerModel) {.impl: "fixedinventorycontainermodel_releaseResources".} =
  self.getContainer().removeSizeChangeListener(self.asSizeListener)
  InventoryContainerModel_releaseResources(self)

proc tick(self: FixedInventoryContainerModel, ticks: int32) {.impl: "fixedinventorycontainermodel_tick".} =
  var i = 0'i32
  while i < self.getContainerSize():
    var item = initItemInstance()
    if not self.isClientSide:
      discard item.assign(self.getContainer().getItem(i))
    else:
      discard item.assign(self.getItem(i))
    if item.valid and item.item != nil and not item.isNull():
      item.inventoryTick(self.player.getLevel(), self.player, i, ticks == i)
    inc i

proc containerContentChanged(self: FixedInventoryContainerModel, slot: int32) {.impl: "fixedinventorycontainermodel_containerContentChanged".} =
  let offset = self.containerOffset
  if offset <= slot and slot < self.getContainerSize() + offset and not self.isClientSide:

    let fresh = self.getContainer().getItem(slot)
    self.networkUpdateItem(slot, fresh, fresh)

proc containerSizeChanged(self: FixedInventoryContainerModel, size: int32) {.impl: "fixedinventorycontainermodel_containerSizeChanged".} =
  self.resize(size)

proc postInit(self: FixedInventoryContainerModel) {.impl: "fixedinventorycontainermodel_postInit".} =
  self.getContainer().addSizeChangeListener(self.asSizeListener)
  FilteredInventoryContainerModel_postInit(self)
  self.refreshContainer()

proc refreshContainer(self: FixedInventoryContainerModel) {.impl: "fixedinventorycontainermodel_refreshContainer".} =
  self.resize(self.getContainer().getContainerSize())
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    let fresh = self.getContainer().getItem(i)
    self.networkUpdateItem(i, fresh, fresh)

proc onItemChanged(self: FixedInventoryContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "fixedinventorycontainermodel_onItemChanged".} =
  ContainerModel_onItemChanged(self, slot, oldItem, newItem)
  if not self.isClientSide:
    self.getContainer().setItem(slot + self.containerOffset, newItem)

proc refreshSlot(self: FixedInventoryContainerModel, slot: int32) {.impl: "fixedinventorycontainermodel_refreshSlot".} =
  let fresh = self.getContainer().getItem(slot)
  self.networkUpdateItem(slot, fresh, fresh)

proc getContainer(self: FixedInventoryContainerModel): Container {.impl: "fixedinventorycontainermodel_getContainer".} =
  self.player.getLevel().getLevelData().getFixedInventory2()
