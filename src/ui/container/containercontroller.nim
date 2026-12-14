import api

proc construct(self: ContainerController, model: ContainerModel, dropItemsOnDelete: bool) {.impl: "containercontroller_construct".} =
  self.containerModel = weak(model)
  self.dropItemsOnDelete = dropItemsOnDelete

proc destruct(self: ContainerController) {.impl: "containercontroller_destruct".} =
  self.containerModel.reset()

func present(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc getItem(self: ContainerController, slot: int32): var ItemInstance {.impl: "containercontroller_getItem".} =
  self.containerModel.lock().getItem(slot)

proc getContainerSize(self: ContainerController): int32 {.impl: "containercontroller_getContainerSize".} =
  self.containerModel.lock().getContainerSize()

proc getContainerName(self: ContainerController): string {.impl: "containercontroller_getContainerName".} =
  self.containerModel.lock().getContainerStringName()

proc getContainerModel(self: ContainerController): ContainerModel {.impl: "containercontroller_getContainerModel".} =
  self.containerModel.lock()

proc getDropItemsOnDelete(self: ContainerController): bool {.impl: "containercontroller_getDropItemsOnDelete".} =
  self.dropItemsOnDelete

proc setItem(self: ContainerController, slot: int32, stack: var ContainerItemStack, placeType: ItemPlaceType, a3: bool): bool {.impl: "containercontroller_setItem".} =
  let model = self.containerModel.lock()
  if self.canSet(slot, stack.item, placeType) == 3:
    return false
  let old = initItemInstance(model.getItem(slot))
  var count = 0'i32
  if present(stack.item):
    count = 1
    if placeType == placeType0:
      count = stack.item.count.int32
  if not present(old):
    if not present(stack.item):
      return false
    var placed = initItemInstance(stack.item)
    let maxStack = placed.getMaxStackSize()
    placed.count = maxStack
    if count <= maxStack.int32:
      placed.count = uint8(count)
    model.setItem(slot, placed)
    self.onItemChanged(slot)
    stack.item.remove(count)
    return true
  if not present(stack.item):
    model.setItem(slot, stack.item)
    self.onItemChanged(slot)
    stack = initContainerItemStack(old)
    return true
  if self.canAdd(slot, stack.item, placeType) == 2:
    if not a3:
      return false
    model.setItem(slot, stack.item)
    self.onItemChanged(slot)
    stack = initContainerItemStack(old)
    return true
  let left = self.addItem(slot, count)
  stack.item.remove(count - left)
  true

proc canAdd(self: ContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "containercontroller_canAdd".} =
  if not present(item):
    return 2
  var count = 1'i32
  if placeType == placeType0:
    count = item.count.int32
  if item.isStackable(self.containerModel.lock().getItem(slot)):
    return self.canAdd(slot, count)
  2

proc addItem(self: ContainerController, slot: int32, count: int32): int32 {.impl: "containercontroller_addItem".} =
  let model = self.containerModel.lock()
  let r = self.canAdd(slot, count)
  if r == 1:
    var item = initItemInstance(model.getItem(slot))
    let room = item.getMaxStackSize().int32 - item.count.int32
    item.add(room)
    model.setItem(slot, item)
    self.onItemChanged(slot)
    return count - room
  if r == 0:
    var item = initItemInstance(model.getItem(slot))
    item.add(count)
    model.setItem(slot, item)
    self.onItemChanged(slot)
    return 0
  count

proc removeItem(self: ContainerController, slot: int32, takeType: ItemTakeType): ContainerItemStack {.impl: "containercontroller_removeItem".} =
  if not self.canRemove(slot, takeType):
    return
  let item = self.containerModel.lock().getItem(slot)
  var count = 0'i32
  case takeType
  of takeType0: count = item.count.int32
  of takeType1: count = (item.count.int32 + 1) shr 1
  of takeType2: count = 1
  self.removeItem(slot, count)

proc canRemove(self: ContainerController, slot: int32, takeType: ItemTakeType): bool {.impl: "containercontroller_canRemove".} =
  let item = self.containerModel.lock().getItem(slot)
  if not present(item):
    return false
  var count = 0'i32
  case takeType
  of takeType0: count = item.count.int32
  of takeType1: count = (item.count.int32 + 1) shr 1
  of takeType2: count = 1
  self.canRemove(slot, count)

proc removeItem(self: ContainerController, slot: int32, count: int32): ContainerItemStack {.impl: "containercontroller_removeItemV2".} =
  let model = self.containerModel.lock()
  if not self.canRemove(slot, count):
    return
  var taken = initItemInstance(model.getItem(slot))
  let maxStack = taken.getMaxStackSize()
  taken.count = maxStack
  if (count and 0xff) <= maxStack.int32:
    taken.count = uint8(count and 0xff)
  var rest = initItemInstance(model.getItem(slot))
  rest.remove(count)
  model.setItem(slot, rest)
  self.onItemChanged(slot)
  discard result.item.assign(taken)

proc takeAllItemsOfType(self: ContainerController, stack: var ContainerItemStack, a1: bool): bool {.impl: "containercontroller_takeAllItemsOfType".} =
  let model = self.containerModel.lock()
  if not present(stack.item) or stack.item.count == stack.item.getMaxStackSize():
    return false
  var i = model.getContainerSize()
  while i > 0:
    dec i
    let item = model.getItem(i)
    if not present(item):
      continue
    let maxStack = item.getMaxStackSize()
    if not a1 and item.count == maxStack:
      continue
    if not stack.item.isStackable(item):
      continue
    var n = stack.item.getMaxStackSize().int32 - stack.item.count.int32
    if item.count.int32 <= n:
      n = item.count.int32
    if self.canRemove(i, n):
      discard self.removeItem(i, n)
      stack.item.add(n)
      result = true
      if stack.item.count == stack.item.getMaxStackSize():
        return true

proc autoPlaceItems(self: ContainerController, stack: var ContainerItemStack, results: var seq[AutoPlaceResult], a2: bool): bool {.impl: "containercontroller_autoPlaceItems".} =
  let model = self.containerModel.lock()
  if not present(stack.item) or stack.item.count == 0:
    return false
  let size = model.getContainerSize()
  var remaining = stack.item.count.int32
  for i in 0'i32 ..< size:
    if self.canAdd(i, stack.item, placeType0) != 2:
      remaining = self.addItem(i, remaining)
      let maxStack = stack.item.getMaxStackSize()
      stack.item.count = maxStack
      if (remaining and 0xff) <= maxStack.int32:
        stack.item.count = uint8(remaining and 0xff)
      results.add AutoPlaceResult(name: self.getContainerName(), unk4: i)
      result = true
      if remaining == 0:
        return true
  if a2:
    return
  for i in 0'i32 ..< size:
    if self.setItem(i, stack, placeType0, false):
      results.add AutoPlaceResult(name: self.getContainerName(), unk4: i)
      result = true
    if stack.item.isNull() or stack.item.count == 0:
      return
  for i in 0'i32 ..< size:
    if self.setItem(i, stack, placeType1, false):
      results.add AutoPlaceResult(name: self.getContainerName(), unk4: i)
      result = true
    if stack.item.isNull() or stack.item.count == 0:
      break

proc addToStack(self: ContainerController, slot: int32, stack: ContainerItemStack, takeType: ItemTakeType): ItemInstance {.impl: "containercontroller_addToStack".} =
  var held = initItemInstance(stack.item)
  let item = self.containerModel.lock().getItem(slot)
  if held.isStackable(item):
    let room = held.getMaxStackSize().int32 - held.count.int32
    var n = (item.count.int32 + 1) shr 1
    if takeType == takeType0:
      n = item.count.int32
    if room <= n:
      n = room
    if n > 0 and self.canRemove(slot, n):
      let removed = self.removeItem(slot, n)
      held.add(removed.item.count.int32)
  held

proc canSet(self: ContainerController, item: ItemInstance, allowPartial: bool): bool {.impl: "containercontroller_canSet".} =
  let size = self.containerModel.lock().getContainerSize()
  for i in 0'i32 ..< size:
    let r = self.canSet(i, item, placeType0)
    if (r or 2) == 2 or (allowPartial and r == 1):
      return true
  false

proc canSet(self: ContainerController, slot: int32, item: ItemInstance, placeType: ItemPlaceType): int32 {.impl: "containercontroller_canSetV2".} =
  let model = self.containerModel.lock()
  if slot < 0 or slot >= model.getContainerSize():
    return 3
  let current = model.getItem(slot)
  if present(item) and not self.isItemAllowed(item):
    return 3
  if not present(current):
    return 0
  if self.canAdd(slot, item, placeType) == 0: 2 else: 1

proc canSet(self: ContainerController, slot: int32, item: ItemInstance, allowPartial: bool): bool {.impl: "containercontroller_canSetV3".} =
  let r = self.canSet(slot, item, placeType0)
  (r or 2) == 2 or (r == 1 and allowPartial)

proc isItemAllowed(self: ContainerController, item: ItemInstance): bool {.impl: "containercontroller_isItemAllowed".} =
  true

proc isItemFiltered(self: ContainerController, item: ItemInstance): bool {.impl: "containercontroller_isItemFiltered".} =
  not self.isItemAllowed(item)

proc getSetCount(self: ContainerController, item: ItemInstance): int32 {.impl: "containercontroller_getSetCount".} =
  let size = self.containerModel.lock().getContainerSize()
  for i in 0'i32 ..< size:
    result += self.getSetCount(i, item)

proc getSetCount(self: ContainerController, slot: int32, item: ItemInstance): int32 {.impl: "containercontroller_getSetCountV2".} =
  if present(item):
    let current = self.containerModel.lock().getItem(slot)
    if item.isStackable(current):
      return current.getMaxStackSize().int32 - current.count.int32
  0

proc canAdd(self: ContainerController, slot: int32, count: int32): int32 {.impl: "containercontroller_canAddV2".} =
  let item = self.containerModel.lock().getItem(slot)
  if self.isItemAllowed(item):
    let room = item.getMaxStackSize().int32 - item.count.int32
    if count <= room:
      return 0
    if room > 0:
      return 1
  2

proc canRemove(self: ContainerController, slot: int32, count: int32): bool {.impl: "containercontroller_canRemoveV2".} =
  let item = self.containerModel.lock().getItem(slot)
  present(item) and count <= item.count.int32

proc onItemChanged(self: ContainerController, slot: int32) {.impl: "containercontroller_onItemChanged".} =
  discard
