import api

proc construct(self: OffhandContainerModel, enumName: ContainerEnumName, size: int32, player: Player) {.impl: "offhandcontainermodel_construct".} =
  construct(ContainerModel(self), enumName, size, 0)
  self.player = player

proc destruct(self: OffhandContainerModel) {.impl: "offhandcontainermodel_destruct".} =
  ContainerModel_destruct(self)

proc containerContentChanged(self: OffhandContainerModel, slot: int32) {.impl: "offhandcontainermodel_containerContentChanged".} =
  ContainerModel_containerContentChanged(self, slot)
  if slot >= 0 and slot < self.getContainerSize():
    self.setItem(slot, self.player.getOffhandSlot()[])

proc refreshSlot(self: OffhandContainerModel, slot: int32) {.impl: "offhandcontainermodel_refreshSlot".} =
  if slot >= 0 and slot < self.getContainerSize():
    self.setItem(slot, self.player.getOffhandSlot()[])

proc isValid(self: OffhandContainerModel): bool {.impl: "offhandcontainermodel_isValid".} =
  self.player.isAlive() and not self.player.isRemoved()

proc postInit(self: OffhandContainerModel) {.impl: "offhandcontainermodel_postInit".} =
  self.setItem(0, self.player.getOffhandSlot()[])

proc refreshContainer(self: OffhandContainerModel) {.impl: "offhandcontainermodel_refreshContainer".} =
  self.setItem(0, self.player.getOffhandSlot()[])

proc onItemChanged(self: OffhandContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "offhandcontainermodel_onItemChanged".} =
  self.player.setOffhandSlot(self.getItem(slot))
