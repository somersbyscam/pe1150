import api

template storeCount(it: var ItemInstance, n: int32) =
  it.count = min(uint8(n and 0xff), it.getMaxStackSize())

template present(it: ItemInstance): bool =
  it.valid and it.item != nil and not it.isNull()

proc construct(self: Inventory, player: Player) {.impl: "inventory_construct".} =
  construct(FillingContainer(self), player, 9, 9, ctInventory)
  self.setupDefault()

proc setupDefault(self: Inventory) {.impl: "inventory_setupDefault".} =
  discard self.clearInventory(54)
  if self.isCreative():
    discard self.items[9].assign(initItemInstance(Block.mStone))
    discard self.items[10].assign(initItemInstance(Block.mCobblestone))
    discard self.items[11].assign(initItemInstance(Block.mDirt))
    discard self.items[12].assign(initItemInstance(Block.mWoodPlanks))
    discard self.items[13].assign(initItemInstance(Block.mWoodPlanks, 1, 1))
    discard self.items[14].assign(initItemInstance(Block.mTorch))
    discard self.items[15].assign(initItemInstance(Block.mBrickStairs))
    discard self.items[16].assign(initItemInstance(Block.mCobblestoneWall))
    discard self.items[17].assign(initItemInstance(Block.mSapling, 1, 0))
    for i in 0'i32 .. 8'i32:
      discard self.linkSlot(i, i + 9)
  var i = 0
  while i < self.items.len:
    if not self.items[i].isNull() and self.isCreative():
      self.items[i].storeCount(int32(self.items[i].getMaxStackSize()))
    elif i < 9:
      self.items[i].setNull()
    inc i

proc destruct(self: Inventory) {.impl: "inventory_destruct".} =
  FillingContainer_destruct(self)

proc load(self: Inventory, list: ListTag) {.impl: "inventory_load".} =
  FillingContainer_load(self, list)
  for i in 0'i32 ..< 9'i32:
    let linked = self.getLinkedSlot(i)
    if linked > 0x2c:

      if linked < self.items.len.int32 and not self.items[linked].isNull():
        let free = self.getFreeSlot()
        if uint32(free - 9) < 0x24'u32:
          self.setItem(free, self.items[linked])
          self.setItem(linked, ItemInstance.EMPTY_ITEM)
          discard self.linkSlot(i, free)

proc getContainerSize(self: Inventory): int32 {.impl: "inventory_getContainerSize".} =
  self.items.len.int32

proc getEmptySlotsCount(self: Inventory): int32 {.impl: "inventory_getEmptySlotsCount".} =
  self.getEmptySlotsCount(self.getLinkedSlotsCount(), self.getContainerSize() - 9)

proc setContainerSize(self: Inventory, size: int32) {.impl: "inventory_setContainerSize".} =
  let old = self.items.len
  if size < old.int32:
    self.items.setLen(size)
  elif size > old.int32:
    self.items.setLen(size)
    for i in old ..< self.items.len:
      self.items[i] = initItemInstance()

proc getSelectionSize(T: typedesc[Inventory]): int32 {.impl: "inventory_getSelectionSize".} =
  9

proc clearInventoryWithDefault(self: Inventory, unused: bool) {.impl: "inventory_clearInventoryWithDefault".} =
  discard self.clearInventory(-1)
  self.setupDefault()

proc tick(self: Inventory, selectedSlot: int32) {.impl: "inventory_tick".} =
  let linked = self.getLinkedSlot(selectedSlot)
  var i = 9'i32
  while i < self.items.len.int32:
    if not self.items[i].isNull():
      let base = if i > 0x2c: 0x2d'i32 else: 9'i32
      let level = self.player.getRegion().getLevel2()
      self.items[i].inventoryTick(level, self.player, i - base, linked == i)
    inc i

proc moveToSelectionSlot(self: Inventory, slot: int32, inventorySlot: int32): bool {.impl: "inventory_moveToSelectionSlot".} =
  self.linkSlot(slot, inventorySlot)

proc moveToEmptySelectionSlot(self: Inventory, slot: int32): bool {.impl: "inventory_moveToEmptySelectionSlot".} =
  self.linkEmptySlot(slot)

proc doDrop(self: Inventory, item: var ItemInstance, randomly: bool) {.impl: "inventory_doDrop".} =
  if self.player != nil:
    self.player.drop(item, randomly)

proc add(self: Inventory, item: var ItemInstance, linkEmptySlot: bool): bool {.impl: "inventory_add".} =
  if self.player != nil and self.player.unk109c:
    return true
  let space = self.getSlotWithRemainingSpace(item)
  let free = self.getFreeSlot()
  if cast[uint32](space) < 0x2d'u32 or cast[uint32](free) < 0x2d'u32:
    return FillingContainer_add(self, item, linkEmptySlot)
  false

proc canAdd(self: Inventory, item: ItemInstance): bool {.impl: "inventory_canAdd".} =
  if self.isCreative():
    return true
  let space = self.getSlotWithRemainingSpace(item)
  let free = self.getFreeSlot()
  if cast[uint32](space) < 0x2d'u32 or cast[uint32](free) < 0x2d'u32:
    return FillingContainer_canAdd(self, item)
  false

proc removeItemInstance(self: Inventory, item: ptr ItemInstance): bool {.impl: "inventory_removeItemInstance".} =
  var i = 9'i32
  while i < self.items.len.int32:
    if item == addr self.items[i]:
      self.clearSlot(i)
      return true
    inc i
  false

proc dropAll(self: Inventory, onlyClearContainer: bool) {.impl: "inventory_dropAll".} =
  self.dropAll(self.getLinkedSlotsCount(), self.getContainerSize(), onlyClearContainer)

proc clearSlot(self: Inventory, slot: int32) {.impl: "inventory_clearSlot".} =
  if slot < 0:
    return
  if slot < self.getLinkedSlotsCount():
    let v = self.linkedSlots[slot]
    if v != -1:
      self.release(v)
      self.unlinkSlot(slot)
  else:
    var i = 0'i32
    while i < self.getLinkedSlotsCount():
      if self.getLinkedSlot(i) == slot:
        self.unlinkSlot(i)
        break
      inc i
    self.release(slot)

proc getLinkedSlotForItem(self: Inventory, slot: int32): int32 {.impl: "inventory_getLinkedSlotForItem".} =
  var i = 0'i32
  while i < self.getLinkedSlotsCount():
    if self.getLinkedSlot(i) == slot:
      return i
    inc i
  -1

proc getLinkedSlotForItemIdAndAux(self: Inventory, id: int32, aux: int32): int32 {.impl: "inventory_getLinkedSlotForItemIdAndAux".} =
  let n = self.getLinkedSlotsCount()
  var i = 0'i32
  while i < n:
    let it = self.getLinked(i)
    if present(it) and it.getId() == id and int32(int16(it.getAuxValue())) == aux:
      return i
    inc i
  -1

proc getLinkedSlotForExactItem(self: Inventory, item: ItemInstance): int32 {.impl: "inventory_getLinkedSlotForExactItem".} =
  let n = self.getLinkedSlotsCount()
  var i = 0'i32
  while i < n:
    if self.getLinked(i).matchesItem(item):
      return i
    inc i
  -1

proc getComplexItems(self: Inventory): seq[ItemInstance] {.impl: "inventory_getComplexItems".} =
  for it in self.items:
    if not it.isNull() and it.item != nil and it.item.isComplex():
      result.add initItemInstance(it)
