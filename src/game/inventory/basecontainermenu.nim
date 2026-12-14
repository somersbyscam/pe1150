import api

proc construct(self: BaseContainerMenu, player: Player, containerType: ContainerType) {.impl: "basecontainermenu_construct".} =
  self.containerManager = BaseContainerMenuManager(menu: self)
  self.player = player
  self.lastSlots = @[]
  self.containerId = ContainerID(-1)
  self.containerType = containerType

proc destruct(self: BaseContainerMenu) {.impl: "basecontainermenu_destruct".} =
  self.lastSlots = @[]

proc setData(self: BaseContainerMenu, id: int32, value: int32) {.impl: "basecontainermenu_setData".} =
  discard

proc broadcastChanges(self: BaseContainerMenu) {.impl: "basecontainermenu_broadcastChanges".} =
  let items = self.getItems()
  if items.len == self.lastSlots.len:
    var i = 0'i32
    while i < items.len.int32:
      if not self.lastSlots[i].matches(items[i]) or self.isSlotDirty(i):
        self.player.slotChanged(self.containerManager, i, self.lastSlots[i], items[i], self.isResultSlot(i))
        discard self.lastSlots[i].assign(items[i])
      inc i
  else:
    self.lastSlots = items
    self.player.refreshContainer(self.containerManager, self.lastSlots)

proc distanceCheck(self: BaseContainerMenu, pos: BlockPos, maxDistSqr: float32): bool {.impl: "basecontainermenu_distanceCheck".} =
  not (self.player.distanceSqrToBlockPosCenter(pos) > maxDistSqr * maxDistSqr)

proc isSlotDirty(self: BaseContainerMenu, slot: int32): bool {.impl: "basecontainermenu_isSlotDirty".} =
  false

proc isResultSlot(self: BaseContainerMenu, slot: int32): bool {.impl: "basecontainermenu_isResultSlot".} =
  false

proc getContainerId(self: BaseContainerMenu): ContainerID {.impl: "basecontainermenu_getContainerId".} =
  self.containerId

proc setContainerId(self: BaseContainerMenu, id: ContainerID) {.impl: "basecontainermenu_setContainerId".} =
  self.containerId = id

proc getContainerType(self: BaseContainerMenu): ContainerType {.impl: "basecontainermenu_getContainerType".} =
  self.containerType

proc setContainerType(self: BaseContainerMenu, containerType: ContainerType) {.impl: "basecontainermenu_setContainerType".} =
  self.containerType = containerType

proc containerContentChanged(self: BaseContainerMenu, slot: int32) {.impl: "basecontainermenu_containerContentChanged".} =
  discard

proc setLastSlot(self: BaseContainerMenu, slot: int32, item: ItemInstance) {.impl: "basecontainermenu_setLastSlot".} =
  let items = self.getItems()
  if items.len != self.lastSlots.len:
    self.lastSlots = items
    self.player.refreshContainer(self.containerManager, self.lastSlots)
  if slot > -1 and slot < self.lastSlots.len.int32:
    discard self.lastSlots[slot].assign(item)
