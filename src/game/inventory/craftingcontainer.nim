import api

proc construct(self: CraftingContainer, width: int32, height: int32) {.impl: "craftingcontainer_construct".} =
  construct(Container(self), if width != 2: ctWorkbench else: ctInventory)
  self.width = width
  self.items = newSeq[ItemInstance](width * height)
  for i in 0 ..< self.items.len:
    self.items[i] = initItemInstance()

proc destruct(self: CraftingContainer) {.impl: "craftingcontainer_destruct".} =
  self.items = @[]
  Container_destruct(self)

proc getItem(self: CraftingContainer, slot: int32): var ItemInstance {.impl: "craftingcontainer_getItem".} =
  if slot > -1 and slot < self.getContainerSize():
    return self.items[slot]
  ItemInstance.EMPTY_ITEM

proc getItem(self: CraftingContainer, x: int32, y: int32): var ItemInstance {.impl: "craftingcontainer_getItemV2".} =
  if x < 0 or self.width <= x:
    return ItemInstance.EMPTY_ITEM
  self.getItem(self.width * y + x)

proc setItem(self: CraftingContainer, slot: int32, item: ItemInstance) {.impl: "craftingcontainer_setItem".} =
  if slot >= 0 and slot < self.items.len.int32:
    discard self.items[slot].assign(item)
  self.setContainerChanged(0)

proc removeItem(self: CraftingContainer, slot: int32, count: int32) {.impl: "craftingcontainer_removeItem".} =
  if slot >= 0 and slot < self.items.len.int32 and self.items[slot].valid and
      self.items[slot].item != nil and not self.items[slot].isNull():
    if count < int32(self.items[slot].count):
      self.items[slot].remove(count)
      if self.items[slot].count == 0:
        discard self.items[slot].assign(initItemInstance())
    else:
      discard self.items[slot].assign(initItemInstance())
  self.setContainerChanged(0)

proc getContainerSize(self: CraftingContainer): int32 {.impl: "craftingcontainer_getContainerSize".} =
  self.items.len.int32

proc getMaxStackSize(self: CraftingContainer): int32 {.impl: "craftingcontainer_getMaxStackSize".} =
  64

proc setContainerChanged(self: CraftingContainer, slot: int32) {.impl: "craftingcontainer_setContainerChanged".} =
  discard

proc startOpen(self: CraftingContainer, player: Player) {.impl: "craftingcontainer_startOpen".} =
  discard

proc stopOpen(self: CraftingContainer, player: Player) {.impl: "craftingcontainer_stopOpen".} =
  discard
