import api

proc construct(self: InventoryMenu, player: Player, container: Container) {.impl: "inventorymenu_construct".} =
  construct(BaseContainerMenu(self), player, ctContainer)
  self.container = container
  var items: seq[ItemInstance]
  if container != nil:
    var i = 9'i32
    while i < self.container.getContainerSize():
      items.add initItemInstance(self.container.getItem(i))
      inc i
  self.lastSlots = items
  self.player.refreshContainer(self.containerManager, self.lastSlots)

proc destruct(self: InventoryMenu) {.impl: "inventorymenu_destruct".} =
  BaseContainerMenu_destruct(self)

proc setSlot(self: InventoryMenu, slot: int32, item: ItemInstance) {.impl: "inventorymenu_setSlot".} =
  if self.container != nil:
    self.container.setItem(slot + 9, item)

proc getSlot(self: InventoryMenu, slot: int32): var ItemInstance {.impl: "inventorymenu_getSlot".} =
  if self.container == nil:
    return ItemInstance.EMPTY_ITEM
  self.container.getItem(slot + 9)

proc removeSlot(self: InventoryMenu, slot: int32, count: int32) {.impl: "inventorymenu_removeSlot".} =
  if self.container != nil:
    self.container.removeItem(slot, count)

proc getItems(self: InventoryMenu): seq[ItemInstance] {.impl: "inventorymenu_getItems".} =
  if self.container != nil:
    var i = 9'i32
    while i < self.container.getContainerSize():
      result.add initItemInstance(self.container.getItem(i))
      inc i
