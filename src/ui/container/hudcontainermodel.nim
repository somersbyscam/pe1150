import api
import ui/container/uicontainertypes

proc construct(self: HudContainerModel, enumName: ContainerEnumName, player: Player) {.impl: "hudcontainermodel_construct".} =
  construct(ContainerModel(self), enumName, 0x36, 0)
  self.player = player
  self.init()

proc init(self: HudContainerModel) {.impl: "hudcontainermodel_init".} =
  self.player.getSupplies().addListener(self.asContentListener)
  self.refreshContainer()

proc destruct(self: HudContainerModel) {.impl: "hudcontainermodel_destruct".} =
  self.player.getSupplies().removeListener(self.asContentListener)
  ContainerModel_destruct(self)

proc refreshContainer(self: HudContainerModel) {.impl: "hudcontainermodel_refreshContainer".} =
  let linked = self.player.getSupplies().getLinkedSlots()
  for i, inventorySlot in linked:
    let slots = self.player.getSupplies().getSlots()
    if inventorySlot == -1:
      self.setItem(i.int32, ItemInstance.EMPTY_ITEM)
    else:
      self.setItem(i.int32, slots[inventorySlot][])

proc containerContentChanged(self: HudContainerModel, slot: int32) {.impl: "hudcontainermodel_containerContentChanged".} =
  self.refreshContainer()

proc isValid(self: HudContainerModel): bool {.impl: "hudcontainermodel_isValid".} =
  self.player.isAlive() and not self.player.isRemoved()

proc updateComplexItems(self: HudContainerModel) {.impl: "hudcontainermodel_updateComplexItems".} =
  self.complexItems.setLen(0)
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    let item = initItemInstance(self.getItem(i))
    if item.valid and item.item != nil and not item.isNull() and item.item.isComplex():
      self.complexItems.add initItemInstance(item)

proc refreshSlot(self: HudContainerModel, slot: int32, inventorySlot: int32) {.impl: "hudcontainermodel_refreshSlot".} =
  let slots = self.player.getSupplies().getSlots()
  if inventorySlot == -1:
    self.setItem(slot, ItemInstance.EMPTY_ITEM)
  else:
    self.setItem(slot, slots[inventorySlot][])
