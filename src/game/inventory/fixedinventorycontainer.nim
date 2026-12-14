import api

proc construct(self: FixedInventoryContainer, player: Player, size: int32) {.impl: "fixedinventorycontainer_construct".} =
  construct(FillingContainer(self), player, size, 0, ctFixedInventory)

proc destruct(self: FixedInventoryContainer) {.impl: "fixedinventorycontainer_destruct".} =
  FillingContainer_destruct(self)

proc getContainerSize(self: FixedInventoryContainer): int32 {.impl: "fixedinventorycontainer_getContainerSize".} =
  self.items.len.int32

proc getItems(self: FixedInventoryContainer): seq[ItemInstance] {.impl: "fixedinventorycontainer_getItems".} =
  copyItems(self.items)

proc load(self: FixedInventoryContainer, list: ListTag) {.impl: "fixedinventorycontainer_load".} =
  let n = list.size()
  var loaded = newSeq[ItemInstance](n)
  for i in 0 ..< loaded.len:
    loaded[i] = initItemInstance()
  var count = 0'i32
  var i = 0'i32
  while i != n:
    let ct = CompoundTag(list.get(i))
    let slot = int32(ct.getByte("Slot"))
    if slot < n:
      let it = ItemInstance.fromTag(ct)
      if it.valid and it.item != nil and not it.isNull():
        discard loaded[slot].assign(it)
        inc count
    inc i
  self.setContainerSize(count)
  var dst = 0'i32
  for it in loaded:
    if it.valid and it.item != nil and not it.isNull():
      self.setItem(dst, it)
      inc dst

proc setContainerSize(self: FixedInventoryContainer, size: int32) {.impl: "fixedinventorycontainer_setContainerSize".} =
  let old = self.getContainerSize()
  let had = self.items.len
  if had.int32 != size:
    self.items.setLen(size)
    for i in had ..< self.items.len:
      self.items[i] = initItemInstance()
  self.setSizeChanged(size)
  if size - old > 0:
    var i = self.getContainerSize()
    if i <= size:
      dec i
      while true:
        self.setItem(i, ItemInstance.EMPTY_ITEM)
        inc i
        if i >= size:
          break
  elif size - old < 0:
    self.setContainerChanged(0)

proc tick(self: FixedInventoryContainer, player: Player, selectedSlot: int32) {.impl: "fixedinventorycontainer_tick".} =
  var i = 0'i32
  while i < self.items.len.int32:
    if self.items[i].valid and self.items[i].item != nil and not self.items[i].isNull():
      self.items[i].inventoryTick(player.getLevel(), player, i, selectedSlot == i)
    inc i
