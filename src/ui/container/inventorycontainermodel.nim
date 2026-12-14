import api
import ui/container/uicontainertypes

proc construct(self: InventoryContainerModel, enumName: ContainerEnumName, size: int32, player: Player, offset: int32) {.impl: "inventorycontainermodel_construct".} =
  construct(ContainerModel(self), enumName, size, offset)
  self.player = player
  init(ContainerModel(self))

proc destruct(self: InventoryContainerModel) {.impl: "inventorycontainermodel_destruct".} =
  ContainerModel_destruct(self)

proc containerContentChanged(self: InventoryContainerModel, slot: int32) {.impl: "inventorycontainermodel_containerContentChanged".} =
  let offset = self.containerOffset
  if offset <= slot and slot < self.getContainerSize() + offset:
    let index = slot - self.containerOffset
    self.setItem(index, self.getContainer().getItem(self.containerOffset + index))

proc refreshSlot(self: InventoryContainerModel, slot: int32) {.impl: "inventorycontainermodel_refreshSlot".} =
  self.setItem(slot, self.getContainer().getItem(self.containerOffset + slot))

proc isValid(self: InventoryContainerModel): bool {.impl: "inventorycontainermodel_isValid".} =
  self.player.isAlive() and not self.player.isRemoved()

proc postInit(self: InventoryContainerModel) {.impl: "inventorycontainermodel_postInit".} =
  self.getContainer().addContentChangeListener(self.asContentListener)
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.setItem(i, self.getContainer().getItem(self.containerOffset + i))

proc refreshContainer(self: InventoryContainerModel) {.impl: "inventorycontainermodel_refreshContainer".} =
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.setItem(i, self.getContainer().getItem(self.containerOffset + i))

proc releaseResources(self: InventoryContainerModel) {.impl: "inventorycontainermodel_releaseResources".} =
  self.getContainer().removeContentChangeListener(self.asContentListener)

proc onItemChanged(self: InventoryContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "inventorycontainermodel_onItemChanged".} =
  ContainerModel_onItemChanged(self, slot, oldItem, newItem)
  self.getContainer().setItem(slot + self.containerOffset, newItem)

proc getContainer(self: InventoryContainerModel): Container {.impl: "inventorycontainermodel_getContainer".} =
  self.player.getSupplies().getInventoryContainer()
