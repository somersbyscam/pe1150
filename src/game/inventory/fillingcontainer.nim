import api
from client/app/localplayer import tryLocalDrop
from game/entity/entity import tryDrop

template storeCount(it: var ItemInstance, n: int32) =
  it.count = min(uint8(n and 0xff), it.getMaxStackSize())

template present(it: ItemInstance): bool =
  it.valid and it.item != nil and not it.isNull()

proc rawPresent(self: FillingContainer, idx: int32): bool =
  idx >= 0 and idx < self.items.len.int32 and present(self.items[idx])

proc resizeItems(self: FillingContainer, size: int32) =
  let old = self.items.len
  self.items.setLen(size)
  for i in old ..< self.items.len:
    self.items[i] = initItemInstance()

proc construct(self: FillingContainer, player: Player, numTotalSlots: int32, numLinkedSlots: int32, containerType: ContainerType) {.impl: "fillingcontainer_construct".} =
  construct(Container(self), containerType)
  self.player = player
  self.items = @[]
  self.linkedSlots = newSeq[int32](numLinkedSlots)
  for i in 0 ..< self.linkedSlots.len:
    self.linkedSlots[i] = -1
  self.resizeItems(numTotalSlots)

proc destruct(self: FillingContainer) {.impl: "fillingcontainer_destruct".} =
  self.linkedSlots = @[]
  self.items = @[]
  Container_destruct(self)

proc isCreative(self: FillingContainer): bool {.impl: "fillingcontainer_isCreative".} =
  if self.player == nil:
    return false
  self.player.isCreative()

proc getEmptySlotsCount(self: FillingContainer, first: int32, last: int32): int32 {.impl: "fillingcontainer_getEmptySlotsCount".} =
  var hi = last
  if self.getContainerSize() <= hi:
    hi = self.getContainerSize()
  var i = first
  while i < hi:
    let it = self.getItem(i)
    if not present(it):
      inc result
    inc i

proc clearInventory(self: FillingContainer, resizeTo: int32): int32 {.impl: "fillingcontainer_clearInventory".} =
  let linked = self.linkedSlots.len.int32
  for i in 0 ..< linked:
    self.linkedSlots[i] = -1
  var i = linked
  if i < self.getContainerSize():
    while true:
      if not self.items[i].isNull():
        result += int32(self.items[i].count)
      var idx = i
      if i < self.linkedSlots.len.int32:
        idx = -1
        if i >= 0:
          idx = self.linkedSlots[i]
      if self.rawPresent(idx):
        self.setItem(idx, ItemInstance.EMPTY_ITEM)
      inc i
      if i >= self.getContainerSize():
        break
  var size = resizeTo
  if size < 0:
    size = self.getContainerSize()
  self.resizeItems(size)

proc getLinkedSlotsCount(self: FillingContainer): int32 {.impl: "fillingcontainer_getLinkedSlotsCount".} =
  self.linkedSlots.len.int32

proc release(self: FillingContainer, slot: int32) {.impl: "fillingcontainer_release".} =
  var idx = slot
  if slot < self.linkedSlots.len.int32:
    idx = -1
    if slot >= 0:
      idx = self.linkedSlots[slot]
  if self.rawPresent(idx):
    self.setItem(idx, ItemInstance.EMPTY_ITEM)

proc getAndRemoveResource(self: FillingContainer, item: var ItemInstance, requireExactAux: bool): bool {.impl: "fillingcontainer_getAndRemoveResource".} =
  var checkAux = true
  if not requireExactAux:
    if Recipe.isAnyAuxValue(item) or int16(item.getAuxValue()) == 0x7fff:
      checkAux = false
  let slot = self.getSlotWithItem(item, checkAux, requireExactAux)
  if slot < 0:
    return false
  discard item.assign(self.items[slot])
  item.storeCount(1)
  self.items[slot].remove(1)
  if present(self.items[slot]):
    return true
  self.clearSlot(slot)
  true

proc getSlotWithItem(self: FillingContainer, item: ItemInstance, checkAux: bool, checkData: bool): int32 {.impl: "fillingcontainer_getSlotWithItem".} =
  let selected = self.player.getSelectedItemSlot()
  block:
    let it = self.getItem(selected)
    if present(it) and it.getId() == item.getId():
      if checkAux and int16(it.getAuxValue()) != int16(item.getAuxValue()):
        break
      if not checkData:
        return selected
      if it.hasSameUserData(item) and it.componentsMatch(item):
        return selected
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    let it = self.getItem(i)
    if present(it) and it.getId() == item.getId():
      if not checkAux or int16(it.getAuxValue()) == int16(item.getAuxValue()):
        if not checkData:
          return i
        if it.hasSameUserData(item) and it.componentsMatch(item):
          return i
    inc i
  -1

proc removeResource(self: FillingContainer, id: int32): bool {.impl: "fillingcontainer_removeResource".} =
  if self.player != nil and self.player.isCreative():
    return true
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    if self.getItem(i).getId() == id:
      if i < 0:
        return false
      self.items[i].remove(1)
      if not present(self.items[i]):
        var idx = i
        if i < self.linkedSlots.len.int32:
          idx = self.linkedSlots[i]
        if self.rawPresent(idx):
          self.setItem(idx, ItemInstance.EMPTY_ITEM)
      self.setContainerChanged(i)
      return true
    inc i
  false

proc getSlot(self: FillingContainer, id: int32): int32 {.impl: "fillingcontainer_getSlot".} =
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    if self.getItem(i).getId() == id:
      return i
    inc i
  -1

proc removeResource(self: FillingContainer, item: ItemInstance): bool {.impl: "fillingcontainer_removeResourceV2".} =
  var left = int32(item.count)
  if left != 0:
    while true:
      let slot = self.getSlotWithItem(item, true, true)
      if slot < 0:
        return left == 0
      var n = int32(self.items[slot].count)
      if left < n:
        n = left
      self.items[slot].remove(n)
      left -= n
      if not present(self.items[slot]):
        self.clearSlot(slot)
      if left <= 0:
        break
  true

proc removeResource(self: FillingContainer, item: ItemInstance, requireExactAux: bool, maxCount: int32): int32 {.impl: "fillingcontainer_removeResourceV3".} =
  var left = int32(item.count)
  if maxCount > 0:
    left = maxCount
  while left > 0:
    var slot: int32
    if requireExactAux:
      slot = self.getSlotWithItem(item, true, true)
    else:
      let checkAux = not Recipe.isAnyAuxValue(item) and int16(item.getAuxValue()) != 0x7fff
      slot = self.getSlotWithItem(item, checkAux, false)
    if slot < 0:
      return left
    var n = int32(self.items[slot].count)
    if left < n:
      n = left
    self.items[slot].remove(n)
    left -= n
    if not present(self.items[slot]):
      self.clearSlot(slot)
  0

proc hasResource(self: FillingContainer, id: int32): bool {.impl: "fillingcontainer_hasResource".} =
  if self.player != nil and self.player.isCreative():
    return true
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    if self.getItem(i).getId() == id:
      return i > -1
    inc i
  false

proc swapSlots(self: FillingContainer, a: int32, b: int32) {.impl: "fillingcontainer_swapSlots".} =
  let tmp = initItemInstance(self.items[b])
  discard self.items[b].assign(self.items[a])
  discard self.items[a].assign(tmp)

proc add(self: FillingContainer, item: var ItemInstance, linkEmptySlot: bool): bool {.impl: "fillingcontainer_add".} =
  if not item.valid:
    return true
  if item.item == nil:
    return true
  if item.isNull():
    return true
  if not item.isDamaged():
    var prev = item.count
    while true:
      let left = self.addResource(item, linkEmptySlot)
      item.storeCount(int32(left and 0xff))
      let less = item.count < prev
      if item.count == 0:
        return less
      if prev <= item.count:
        return less
      prev = item.count
  if self.getEmptySlotsCount() == 0:
    return false
  var i = self.linkedSlots.len.int32
  if self.getContainerSize() <= i:
    return false
  while present(self.getItem(i)):
    inc i
    if self.getContainerSize() <= i:
      return false
  if i < 0:
    return false
  self.setItem(i, item)
  if linkEmptySlot:
    discard self.linkEmptySlot(i)
  item.storeCount(0)
  true

proc addResource(self: FillingContainer, item: ItemInstance, linkEmptySlot: bool): int32 {.impl: "fillingcontainer_addResource".} =
  let count = int32(item.count)
  if item.getMaxStackSize() == 1:
    if self.getEmptySlotsCount() == 0:
      return count
    var i = self.linkedSlots.len.int32
    while true:
      if self.getContainerSize() <= i:
        return count
      if not present(self.getItem(i)):
        break
      inc i
    if i < 0:
      return count
    self.setItem(i, item)
    if not linkEmptySlot:
      return 0
    discard self.linkEmptySlot(i)
    return 0
  var slot = self.getSlotWithRemainingSpace(item)
  var hadSpace = true
  if slot < 0:
    if self.getEmptySlotsCount() == 0:
      return count
    slot = self.linkedSlots.len.int32
    if self.getContainerSize() <= slot:
      return count
    while present(self.getItem(slot)):
      inc slot
      if self.getContainerSize() <= slot:
        return count
    if slot < 0:
      return count
    hadSpace = false
  let dst = self.getItem(slot)
  var n = count
  if present(dst):
    if int32(dst.getMaxStackSize()) - int32(dst.count) < count:
      n = int32(dst.getMaxStackSize()) - int32(dst.count)
    if self.getMaxStackSize() - int32(dst.count) < n:
      n = self.getMaxStackSize() - int32(dst.count)
    if n == 0:
      return count
  var copy = initItemInstance(item)
  var base = 0'i32
  if present(dst):
    base = int32(dst.count)
  copy.storeCount((base + n) and 0xff)
  self.setItem(slot, copy)
  if not hadSpace and linkEmptySlot:
    discard self.linkEmptySlot(slot)
  count - n

proc getFreeSlot(self: FillingContainer): int32 {.impl: "fillingcontainer_getFreeSlot".} =
  if self.getEmptySlotsCount() != 0:
    var i = self.linkedSlots.len.int32
    while i < self.getContainerSize():
      if not present(self.getItem(i)):
        return i
      inc i
  -1

proc linkEmptySlot(self: FillingContainer, slot: int32): bool {.impl: "fillingcontainer_linkEmptySlot".} =
  var j = 0'i32
  while j < self.linkedSlots.len.int32:
    if self.linkedSlots[j] == slot:
      return true
    inc j
  j = 0
  while j < self.linkedSlots.len.int32:
    let v = self.linkedSlots[j]
    var it = initItemInstance()
    if self.linkedSlots.len.int32 <= v and v < self.getContainerSize():
      it = self.getItem(v)
    if not present(it):
      self.linkedSlots[j] = slot
      return true
    inc j
  false

proc canAdd(self: FillingContainer, item: ItemInstance): bool {.impl: "fillingcontainer_canAdd".} =
  if (self.player != nil and self.player.isCreative()) or not present(item):
    return true
  if self.getEmptySlotsCount() != 0:
    var i = self.linkedSlots.len.int32
    while i < self.getContainerSize():
      if not present(self.getItem(i)):
        if i > -1:
          return true
        break
      inc i
  self.getSlotWithRemainingSpace(item) > -1

proc getSlotWithRemainingSpace(self: FillingContainer, item: ItemInstance): int32 {.impl: "fillingcontainer_getSlotWithRemainingSpace".} =
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    let it = self.getItem(i)
    if present(it) and item.item != nil and it.item == item.item:
      if MapItem.getMapId(it).id == MapItem.getMapId(item).id and
          it.count < it.getMaxStackSize() and int32(it.count) < self.getMaxStackSize() and
          item.isStackable(it):
        return i
    inc i
  -1

proc removeItem(self: FillingContainer, slot: int32, count: int32) {.impl: "fillingcontainer_removeItem".} =
  var it = initItemInstance(self.getItem(slot))
  if present(it):
    var n = count
    if int32(it.count) <= n:
      n = int32(it.count)
    it.remove(n)
    if present(it):
      self.setItem(slot, it)
    else:
      self.clearSlot(slot)
  self.setContainerChanged(slot)

proc setItem(self: FillingContainer, slot: int32, item: ItemInstance) {.impl: "fillingcontainer_setItem".} =
  if slot >= 0 and slot < self.items.len.int32:
    discard self.items[slot].assign(item)
    self.setContainerChanged(slot)

proc save(self: FillingContainer): ListTag {.impl: "fillingcontainer_save".} =
  result = newListTag()
  var i = 0'i32
  while i < self.items.len.int32:
    var it = initItemInstance(self.items[i])
    if i < self.linkedSlots.len.int32 and self.linkedSlots[i] != -1:
      discard it.assign(initItemInstance(255'i32, 255'i32, self.linkedSlots[i]))
    if it.valid:
      let tag = it.save()
      tag.putByte("Slot", uint8(i and 0xff))
      result.add(tag)
    inc i

proc load(self: FillingContainer, list: ListTag) {.impl: "fillingcontainer_load".} =
  if not (self.player == nil or not self.player.isCreative() or list.size() != 0):
    return
  discard self.clearInventory(-1)
  var i = list.size() - 1
  while i >= 0:
    let entry = list.get(i)
    dec i
    if entry.getId() != tagCompound:
      continue
    let ct = CompoundTag(entry)
    let slot = int32(ct.getByte("Slot"))
    var it = ItemInstance.fromTag(ct)
    if not present(it):
      continue
    let linked = self.linkedSlots.len.int32
    if slot < linked:
      if slot < self.items.len.int32 and it.getId() == 255 and it.count == 255:
        var target = int32(int16(it.getAuxValue()))
        if slot == target:
          target = linked + slot
        if linked <= target and slot < linked and target < self.items.len.int32:
          if target < self.getContainerSize():
            if self.linkedSlots[slot] != target:
              self.linkedSlots[slot] = target
          elif target == -1 and slot < self.linkedSlots.len.int32:
            self.linkedSlots[slot] = -1
    elif slot < 0x60:
      if it.count == 0:
        continue
      if self.player == nil or not self.player.isCreative():
        if self.items.len.int32 <= slot:
          self.doDrop(it, true)
          continue
      if slot < self.items.len.int32:
        self.fixBackwardCompabilityItem(it)
        discard self.items[slot].assign(it)
        self.setContainerChanged(slot)

proc linkSlot(self: FillingContainer, slot: int32, inventorySlot: int32): bool {.impl: "fillingcontainer_linkSlot".} =
  if slot < 0:
    return false
  let linked = self.linkedSlots.len.int32
  if slot >= linked:
    return false
  if inventorySlot >= linked and inventorySlot < self.getContainerSize():
    if self.linkedSlots[slot] == inventorySlot:
      return false
    self.linkedSlots[slot] = inventorySlot
    return true
  if inventorySlot == -1:
    self.linkedSlots[slot] = -1
    return true
  false

proc fixBackwardCompabilityItem(self: FillingContainer, item: var ItemInstance) {.impl: "fillingcontainer_fixBackwardCompabilityItem".} =
  if item.blockObj == Block.mStoneSlab:
    let st = Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x18))
    let aux = uint32(item.getAuxValue())
    let st2 = Block.mStoneSlab.getBlockState(BlockStateBlockStates(0x18))
    discard st2.getMask()
    let v = (((aux and 0xff) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and
      (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))) shl ((st2.endBit + 1'u32 - st2.numBits) and 0x1f)
    item.setAuxValue(int16(v and 0xff))

proc getItem(self: FillingContainer, slot: int32): var ItemInstance {.impl: "fillingcontainer_getItem".} =
  if slot >= 0 and slot < self.items.len.int32:
    let linked = self.linkedSlots.len.int32
    if slot < linked:
      let v = self.linkedSlots[slot]
      if linked <= v and v < self.getContainerSize():
        return self.getItem(v)
    else:
      return self.items[slot]
  ItemInstance.EMPTY_ITEM

proc getLinked(self: FillingContainer, slot: int32): var ItemInstance {.impl: "fillingcontainer_getLinked".} =
  var v = -1'i32
  if slot >= 0 and slot < self.linkedSlots.len.int32:
    v = self.linkedSlots[slot]
  if v < self.linkedSlots.len.int32 or self.getContainerSize() <= v:
    return ItemInstance.EMPTY_ITEM
  self.getItem(v)

proc getMaxStackSize(self: FillingContainer): int32 {.impl: "fillingcontainer_getMaxStackSize".} =
  254

proc getContainerSize(self: FillingContainer): int32 {.impl: "fillingcontainer_getContainerSize".} =
  self.items.len.int32

proc tryDropSlot*(self: FillingContainer, slot: int32, onlyClearContainer, dropAll, randomly: bool): bool =
  var s = slot
  var linkIdx = -1'i32
  if slot >= 0 and slot < self.linkedSlots.len.int32:
    linkIdx = slot
    s = self.linkedSlots[slot]
  else:
    for j in 0'i32 ..< self.linkedSlots.len.int32:
      if self.linkedSlots[j] == slot:
        linkIdx = j
  if s < 0 or s >= self.items.len.int32:
    return true
  if self.items[s].isNull() or self.items[s].count == 0:
    return true
  var n = 1'i32
  if dropAll:
    n = int32(self.items[s].count)
  if not onlyClearContainer:
    var drop = initItemInstance(self.items[s])
    drop.storeCount(n)
    if self of Inventory and self.player of ServerPlayer:
      if not self.player.tryDrop(drop, randomly): return false
    elif self of Inventory and self.player of LocalPlayer:
      if not LocalPlayer(self.player).tryLocalDrop(drop, randomly): return false
    else:
      self.doDrop(drop, randomly)
  self.items[s].remove(n)
  if self.items[s].count == 0:
    var idx = s
    if s < self.linkedSlots.len.int32:
      idx = self.linkedSlots[s]
    if self.rawPresent(idx):
      self.setItem(idx, ItemInstance.EMPTY_ITEM)
    if linkIdx >= 0 and linkIdx < self.linkedSlots.len.int32:
      self.linkedSlots[linkIdx] = -1
  self.setContainerChanged(s)
  result = true

proc dropSlot(self: FillingContainer, slot: int32, onlyClearContainer: bool, dropAll: bool, randomly: bool) {.impl: "fillingcontainer_dropSlot".} =
  discard self.tryDropSlot(slot, onlyClearContainer, dropAll, randomly)

proc unlinkSlot(self: FillingContainer, slot: int32) {.impl: "fillingcontainer_unlinkSlot".} =
  if slot >= 0 and slot < self.linkedSlots.len.int32:
    self.linkedSlots[slot] = -1

proc dropAll(self: FillingContainer, onlyClearContainer: bool) {.impl: "fillingcontainer_dropAll".} =
  let size = self.getContainerSize()
  var i = self.getContainerSize()
  if i > 0:
    i = 0
  let size3 = self.getContainerSize()
  var hi = 0'i32
  if size > -1:
    hi = size
  if size3 < size:
    hi = size3
  while i < hi:
    self.dropSlot(i, onlyClearContainer, true, true)
    self.setContainerChanged(i)
    inc i

proc tryDropRange(self: FillingContainer, first, last: int32, onlyClearContainer: bool): bool =
  result = true
  var size = self.getContainerSize()
  var lo = 0'i32
  if first > -1:
    lo = first
  if size < first:
    lo = size
  size = self.getContainerSize()
  var hi = 0'i32
  if last > -1:
    hi = last
  if size < last:
    hi = size
  while lo < hi:
    if not self.tryDropSlot(lo, onlyClearContainer, true, true):
      result = false
    self.setContainerChanged(lo)
    inc lo

proc dropAll(self: FillingContainer, first: int32, last: int32, onlyClearContainer: bool) {.impl: "fillingcontainer_dropAllV2".} =
  discard self.tryDropRange(first, last, onlyClearContainer)

proc tryDropDeathInventory*(proxy: PlayerInventoryProxy): bool =
  let inv = proxy.inventory
  result = inv.tryDropRange(inv.getLinkedSlotsCount(), inv.getContainerSize(), false)

proc startOpen(self: FillingContainer, player: Player) {.impl: "fillingcontainer_startOpen".} =
  discard

proc stopOpen(self: FillingContainer, player: Player) {.impl: "fillingcontainer_stopOpen".} =
  discard

proc getEmptySlotsCount(self: FillingContainer): int32 {.impl: "fillingcontainer_getEmptySlotsCountV2".} =
  let hi = self.getContainerSize()
  var i = 0'i32
  while i < hi:
    if not present(self.getItem(i)):
      inc result
    inc i

proc getItemCount(self: FillingContainer, id: int32, aux: int32): int32 {.impl: "fillingcontainer_getItemCount".} =
  var i = self.linkedSlots.len.int32
  while i < self.getContainerSize():
    let it = initItemInstance(self.getItem(i))
    if present(it) and it.getId() == id and (aux == 0x7fff or int32(int16(it.getAuxValue())) == aux):
      result += int32(it.count)
    inc i

proc getLinkedSlot(self: FillingContainer, slot: int32): int32 {.impl: "fillingcontainer_getLinkedSlot".} =
  if slot >= 0 and slot < self.linkedSlots.len.int32:
    return self.linkedSlots[slot]
  -1

proc clearSlot(self: FillingContainer, slot: int32) {.impl: "fillingcontainer_clearSlot".} =
  if slot < 0:
    return
  let linked = self.linkedSlots.len.int32
  if slot < linked:
    let v = self.linkedSlots[slot]
    var idx = v
    if v < linked:
      idx = -1
      if v > -1:
        idx = self.linkedSlots[v]
    if self.rawPresent(idx):
      self.setItem(idx, ItemInstance.EMPTY_ITEM)
    self.linkedSlots[slot] = -1
  elif self.rawPresent(slot):
    self.setItem(slot, ItemInstance.EMPTY_ITEM)

proc replace(self: FillingContainer, items: seq[ItemInstance], count: int32) {.impl: "fillingcontainer_replace".} =
  discard self.clearInventory(-1)
  var n = items.len.int32
  if count < n:
    n = count
  if count < 0:
    n = items.len.int32
  let linked = self.linkedSlots.len.int32
  let room = self.getContainerSize() - linked
  if n > room:
    n = room
  var k = 0'i32
  while k < n:
    if not items[k].isNull():
      discard self.items[linked + k].assign(items[k])
    else:
      let idx = linked + k
      if self.rawPresent(idx):
        self.setItem(idx, ItemInstance.EMPTY_ITEM)
    inc k

proc replaceSlot(self: FillingContainer, slot: int32, item: ItemInstance) {.impl: "fillingcontainer_replaceSlot".} =
  if not item.isNull():
    discard self.items[slot].assign(item)
  else:
    var idx = slot
    if slot < self.linkedSlots.len.int32:
      idx = -1
      if slot > -1:
        idx = self.linkedSlots[slot]
    if self.rawPresent(idx):
      self.setItem(idx, ItemInstance.EMPTY_ITEM)

proc getLinkedSlots(self: FillingContainer): var seq[int32] {.impl: "fillingcontainer_getLinkedSlots".} =
  self.linkedSlots

proc doDrop(self: FillingContainer, item: var ItemInstance, randomly: bool) {.impl: "fillingcontainer_doDrop".} =
  discard
