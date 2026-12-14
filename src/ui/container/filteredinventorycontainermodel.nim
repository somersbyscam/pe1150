import api
import ui/container/uicontainertypes

proc construct(self: FilteredInventoryContainerModel, enumName: ContainerEnumName, size: int32, player: Player, offset: int32, filter: ContainerItemFilter) {.impl: "filteredinventorycontainermodel_construct".} =
  construct(InventoryContainerModel(self), enumName, size, player, offset)
  self.filteredSize = 0
  self.filter = filter
  init(ContainerModel(self))

proc destruct(self: FilteredInventoryContainerModel) {.impl: "filteredinventorycontainermodel_destruct".} =
  self.filter = nil
  self.filteredIndices.setLen(0)
  ContainerModel_destruct(self)

proc refreshContainer(self: FilteredInventoryContainerModel) {.impl: "filteredinventorycontainermodel_refreshContainer".} =
  self.filteredIndices.setLen(0)
  let slots = self.getContainer().getSlots()
  var rejected: seq[ItemIndexPair]
  let last = self.containerOffset + self.getContainerSize()
  var i = self.containerOffset
  if i >= last:
    self.filteredSize = 0
    return
  var n = 0'i32
  while i < last:
    var item = initItemInstance()
    discard item.assign(slots[i][])
    if item.valid and item.item != nil and not item.isNull() and self.filter(item):
      self.filteredIndices.add i
      discard self.items[n].assign(item)
      inc n
    else:
      rejected.add ItemIndexPair(inst: initItemInstance(item), index: i)
    inc i
  self.filteredSize = n
  for pair in rejected:
    discard self.items[n].assign(pair.inst)
    self.filteredIndices.add pair.index
    inc n

proc containerContentChanged(self: FilteredInventoryContainerModel, slot: int32) {.impl: "filteredinventorycontainermodel_containerContentChanged".} =
  self.refreshContainer()

proc getFilteredContainerSize(self: FilteredInventoryContainerModel): int32 {.impl: "filteredinventorycontainermodel_getFilteredContainerSize".} =
  self.filteredSize

proc postInit(self: FilteredInventoryContainerModel) {.impl: "filteredinventorycontainermodel_postInit".} =
  self.getContainer().addContentChangeListener(self.asContentListener)
  self.refreshContainer()

proc onItemChanged(self: FilteredInventoryContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "filteredinventorycontainermodel_onItemChanged".} =
  ContainerModel_onItemChanged(self, slot, oldItem, newItem)
  self.getContainer().setItem(self.filteredIndices[slot], newItem)
  self.refreshContainer()

proc getContainer(self: FilteredInventoryContainerModel): Container {.impl: "filteredinventorycontainermodel_getContainer".} =
  self.player.getSupplies().getInventoryContainer()
