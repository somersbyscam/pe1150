import api

proc init(self: FilteredContainerModel) {.impl: "filteredcontainermodel_init".} =
  self.filteredItems.setLen(0)
  for item in Item.mCreativeList:
    self.filteredItems.add initItemInstance(item)
  self.refreshContainer()

proc construct(self: FilteredContainerModel, enumName: ContainerEnumName, size: int32, filter: ContainerItemFilter) {.impl: "filteredcontainermodel_construct".} =
  construct(ContainerModel(self), enumName, size, 0)
  self.filteredSize = 0
  self.filter = filter
  self.init()

proc destruct(self: FilteredContainerModel) {.impl: "filteredcontainermodel_destruct".} =
  self.filter = nil
  self.filteredIndices.setLen(0)
  self.filteredItems.setLen(0)
  ContainerModel_destruct(self)

proc refreshContainer(self: FilteredContainerModel) {.impl: "filteredcontainermodel_refreshContainer".} =
  self.filteredIndices.setLen(0)
  var rejected: seq[ItemIndexPair]
  var i = self.containerOffset
  if i >= self.items.len:
    self.filteredSize = 0
    return
  var n = 0'i32
  while i < self.items.len:
    let item = initItemInstance(self.filteredItems[i])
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

proc containerContentChanged(self: FilteredContainerModel, slot: int32) {.impl: "filteredcontainermodel_containerContentChanged".} =
  self.refreshContainer()

proc getFilteredContainerSize(self: FilteredContainerModel): int32 {.impl: "filteredcontainermodel_getFilteredContainerSize".} =
  self.filteredSize
