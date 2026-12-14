import api

proc construct(self: var ContainerItemStack) {.impl: "containeritemstack_construct".} =
  construct(self.item)
  discard self.item.assign(initItemInstance())

proc construct(self: var ContainerItemStack, item: ItemInstance) {.impl: "containeritemstack_constructV2".} =
  discard self.item.assign(item)

proc `-`(self: var ContainerItemStack, other: ContainerItemStack): ContainerItemStack {.impl: "containeritemstack_operator".} =
  var tmp = initContainerItemStack()
  discard tmp.item.assign(self.item)
  if not self.item.isNull() and self.item.count != 0:
    if not other.item.isNull() and other.item.count != 0:
      var n = 0'i32
      if not other.item.isNull():
        n = int32(other.item.count)
      tmp.decreaseCount(n)
      result.item = initItemInstance(tmp.item)
    else:
      construct(result.item)
      discard result.item.assign(self.item)
  else:
    result.item = initItemInstance(other.item)

proc isEmpty(self: ContainerItemStack): bool {.impl: "containeritemstack_isEmpty".} =
  if self.item.isNull():
    return true
  self.item.count == 0

proc decreaseCount(self: var ContainerItemStack, count: int32) {.impl: "containeritemstack_decreaseCount".} =
  if not self.item.isNull():
    self.item.remove(count)
    if self.item.isNull():
      discard self.item.assign(initItemInstance())

proc getCount(self: ContainerItemStack): int32 {.impl: "containeritemstack_getCount".} =
  if self.item.isNull():
    return 0
  int32(self.item.count)

proc `+`(self: var ContainerItemStack, other: ContainerItemStack): ContainerItemStack {.impl: "containeritemstack_operatorV2".} =
  var tmp = initContainerItemStack()
  discard tmp.item.assign(self.item)
  if not self.item.isNull() and self.item.count != 0:
    if not other.item.isNull() and other.item.count != 0:
      var n = 0'i32
      if not other.item.isNull():
        n = int32(other.item.count)
      if not tmp.item.isNull():
        tmp.item.add(n)
      result.item = initItemInstance(tmp.item)
    else:
      construct(result.item)
      discard result.item.assign(self.item)
  else:
    result.item = initItemInstance(other.item)

proc increaseCount(self: var ContainerItemStack, count: int32) {.impl: "containeritemstack_increaseCount".} =
  if not self.item.isNull():
    self.item.add(count)

proc getItemInstance(self: var ContainerItemStack): var ItemInstance {.impl: "containeritemstack_getItemInstance".} =
  self.item

proc getItemInstance(self: ContainerItemStack): lent ItemInstance {.impl: "containeritemstack_getItemInstanceV2".} =
  self.item
