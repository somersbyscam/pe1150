import api

func present(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc buildContainerControllers(self: ContainerManagerController) {.impl: "containermanagercontroller_buildContainerControllers".} =
  for model in self.containerManagerModel.lock().getContainers().values:
    let controller = ContainerFactory.createController(model)
    self.containers[controller.getContainerName()] = controller

proc construct(self: ContainerManagerController, model: ContainerManagerModel) {.impl: "containermanagercontroller_construct".} =
  self.weakSelf = weak(self)
  self.containerManagerModel = weak(model)
  self.containerDirty = false
  self.buildContainerControllers()

proc destruct(self: ContainerManagerController) {.impl: "containermanagercontroller_destruct".} =
  self.splitStackSlots.setLen(0)
  self.containers.clear()
  self.containerManagerModel.reset()
  self.weakSelf.reset()

proc registerContainerCallbacks(self: ContainerManagerController) {.impl: "containermanagercontroller_registerContainerCallbacks".} =
  for controller in self.containers.values:
    let model = controller.getContainerModel()
    if model != nil:
      let weakSelf = self.weakSelf
      model.registerOnContainerChangedCallback(proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
        let owner = weakSelf.lock()
        if owner != nil:
          owner.containerDirty = true)

proc getContainerManagerModel(self: ContainerManagerController): ContainerManagerModel {.impl: "containermanagercontroller_getContainerManagerModel".} =
  self.containerManagerModel.lock()

proc getContainerController(self: ContainerManagerController, name: string): ContainerController {.impl: "containermanagercontroller_getContainerController".} =
  self.containers.getOrDefault(name)

proc getContainerModel(self: ContainerManagerController, name: string): ContainerModel {.impl: "containermanagercontroller_getContainerModel".} =
  self.containers.getOrDefault(name).getContainerModel()

proc getItemInstance(self: ContainerManagerController, name: string, slot: int32): var ItemInstance {.impl: "containermanagercontroller_getItemInstance".} =
  self.containers.getOrDefault(name).getItem(slot)

proc isItemFiltered(self: ContainerManagerController, item: ItemInstance): bool {.impl: "containermanagercontroller_isItemFiltered".} =
  for controller in self.containers.values:
    if not controller.isItemFiltered(item):
      return false
  true

proc isItemFiltered(self: ContainerManagerController, names: seq[string], item: ItemInstance): bool {.impl: "containermanagercontroller_isItemFilteredV2".} =
  for name in names:
    if not self.containers.getOrDefault(name).isItemFiltered(item):
      return false
  true

proc isItemFiltered(self: ContainerManagerController, name: string, item: ItemInstance): bool {.impl: "containermanagercontroller_isItemFilteredV3".} =
  self.containers.getOrDefault(name).isItemFiltered(item)

proc getStackCount(self: ContainerManagerController, name: string, slot: int32): uint8 {.impl: "containermanagercontroller_getStackCount".} =
  self.containers.getOrDefault(name).getItem(slot).count

proc getAndResetContainerDirty(self: ContainerManagerController): bool {.impl: "containermanagercontroller_getAndResetContainerDirty".} =
  result = self.containerDirty
  self.containerDirty = false

proc handleTakeAmount(self: ContainerManagerController, stack: var ContainerItemStack, amount: int32, name: string, slot: int32) {.impl: "containermanagercontroller_handleTakeAmount".} =
  stack.item = self.containers.getOrDefault(name).removeItem(slot, amount).item
  self.onItemAcquired(stack, name)

proc handleTakeAmount(self: ContainerManagerController, stack: var ContainerItemStack, takeType: ItemTakeType, name: string, slot: int32) {.impl: "containermanagercontroller_handleTakeAmountV2".} =
  stack.item = self.containers.getOrDefault(name).removeItem(slot, takeType).item
  self.onItemAcquired(stack, name)

proc onItemAcquired(self: ContainerManagerController, stack: ContainerItemStack, name: string) {.impl: "containermanagercontroller_onItemAcquired".} =
  discard

proc handleTakeAll(self: ContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "containermanagercontroller_handleTakeAll".} =
  discard self.containers.getOrDefault(name).setItem(slot, stack, placeType0, true)
  self.onItemAcquired(stack, name)

proc handlePlaceAll(self: ContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "containermanagercontroller_handlePlaceAll".} =
  discard self.containers.getOrDefault(name).setItem(slot, stack, placeType0, true)

proc handleTakeHalf(self: ContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "containermanagercontroller_handleTakeHalf".} =
  stack.item = self.containers.getOrDefault(name).removeItem(slot, takeType1).item
  self.onItemAcquired(stack, name)

proc handlePlaceOne(self: ContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "containermanagercontroller_handlePlaceOne".} =
  let controller = self.containers.getOrDefault(name)
  discard controller.setItem(slot, stack, placeType1, stack.item.count == 1)

proc handleAutoPlace(self: ContainerManagerController, amount: int32, name: string, slot: int32, items: seq[AutoPlaceItem], results: var seq[AutoPlaceResult]) {.impl: "containermanagercontroller_handleAutoPlace".} =
  let source = self.containers.getOrDefault(name)
  let slotItem = source.getItem(slot)
  if not present(slotItem):
    return
  let item = slotItem
  var count = 0'i32
  var fits = false
  if source.canSet(item, false):
    fits = true
    count = item.count.int32
  else:
    if items.len == 0:
      return
    for target in items:
      if self.containers.getOrDefault(target.name).canSet(item, false):
        fits = true
        count = item.count.int32
        break
      count += self.containers.getOrDefault(target.name).getSetCount(item)
      if count >= item.count.int32:
        break
  if count < 1:
    if not fits:
      return
  else:
    var wanted = amount
    if item.count.int32 <= wanted:
      wanted = item.count.int32
    if wanted <= count:
      count = wanted
  var stack = self.containers.getOrDefault(name).removeItem(slot, count)
  self.onItemAcquired(stack, name)
  for target in items:
    if self.containers.getOrDefault(target.name).autoPlaceItems(stack, results, true) and target.unk4:
      if not stack.isEmpty():
        discard self.containers.getOrDefault(name).setItem(slot, stack, placeType0, true)
      return
  for target in items:
    if self.containers.getOrDefault(target.name).autoPlaceItems(stack, results, false) and target.unk4:
      if not stack.isEmpty():
        discard self.containers.getOrDefault(name).setItem(slot, stack, placeType0, true)
      return
  if not stack.isEmpty():
    discard self.containers.getOrDefault(name).autoPlaceItems(stack, results, false)

proc handleSplit(self: ContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32, a3: bool) {.impl: "containermanagercontroller_handleSplit".} =
  stack.item = self.coalesceSplitStack(stack).item
  var found = false
  for split in self.splitStackSlots:
    if split.unk0 == slot and split.containerName == name:
      found = true
      break
  let controller = self.containers.getOrDefault(name)
  let slotItem = controller.getItem(slot)
  var count = 0'u32
  var maxStack = 0'u32
  if present(slotItem):
    count = slotItem.count.uint32
    maxStack = slotItem.getMaxStackSize().uint32
  var probe = stack.item
  probe.count = if probe.getMaxStackSize() != 0: 1 else: 0
  let canSet = self.containers.getOrDefault(name).canSet(slot, probe, false)
  if self.splitStackSlots.len != stack.item.count.int and count <= maxStack - 1 and canSet and not found:
    self.splitStackSlots.add ContainerSplitStackSlot(unk0: slot, containerName: name, unk8: 0)
  if self.splitStackSlots.len > 1:
    stack.item = self.spreadStackInContainers(stack, a3).item

proc coalesceSplitStack(self: ContainerManagerController, stack: var ContainerItemStack): ContainerItemStack {.impl: "containermanagercontroller_coalesceSplitStack".} =
  let original = initItemInstance(stack.item)
  var i = 0
  while i < self.splitStackSlots.len:
    let split = self.splitStackSlots[i]
    let controller = self.containers.getOrDefault(split.containerName)
    let item = controller.getItem(split.unk0)
    if not present(item):
      inc i
    elif not item.isStackable(original):
      self.splitStackSlots.delete(i)
    else:
      var count = split.unk8
      if item.count.int32 <= count:
        count = item.count.int32
      let removed = controller.removeItem(split.unk0, count)
      stack.item.add(removed.item.count.int32)
      inc i
  ContainerItemStack(item: initItemInstance(stack.item))

proc spreadStackInContainers(self: ContainerManagerController, stack: var ContainerItemStack, a1: bool): ContainerItemStack {.impl: "containermanagercontroller_spreadStackInContainers".} =
  let original = initItemInstance(stack.item)
  var remaining = original.count.int32
  let slots = self.splitStackSlots.len
  var each = 1'i32
  if not a1:
    let share = remaining div slots.int32
    if share > 0:
      each = share
  if slots != 0 and each <= remaining:
    var i = 0
    while true:
      let split = self.splitStackSlots[i]
      let controller = self.containers.getOrDefault(split.containerName)
      let item = controller.getItem(split.unk0)
      var placed = each
      if present(item):
        placed = item.getMaxStackSize().int32 - item.count.int32
        if each < placed:
          placed = each
      var part = initContainerItemStack(original)
      let maxStack = part.item.getMaxStackSize()
      part.item.count = maxStack
      if (placed and 0xff) <= maxStack.int32:
        part.item.count = uint8(placed and 0xff)
      discard self.containers.getOrDefault(split.containerName).setItem(split.unk0, part, placeType0, true)
      self.splitStackSlots[i].unk8 = placed
      remaining -= placed
      if i == slots - 1:
        break
      inc i
      if each > remaining:
        break
  if each == 1 and remaining == 0:
    return initContainerItemStack()
  let maxStack = stack.item.getMaxStackSize()
  stack.item.count = maxStack
  if (remaining and 0xff) <= maxStack.int32:
    stack.item.count = uint8(remaining and 0xff)
  ContainerItemStack(item: initItemInstance(stack.item))

proc handleCoalesceStack(self: ContainerManagerController, stack: var ContainerItemStack, name: string, names: var seq[string]) {.impl: "containermanagercontroller_handleCoalesceStack".} =
  for pass in 0 .. 1:
    for target in names:
      var held = ContainerItemStack(item: stack.item)
      discard self.containers.getOrDefault(target).takeAllItemsOfType(held, pass == 1)
      let gained = held - stack
      self.onItemAcquired(gained, target)
      stack.item = held.item

proc resetSplitStack(self: ContainerManagerController) {.impl: "containermanagercontroller_resetSplitStack".} =
  self.splitStackSlots.setLen(0)

proc isValid(self: ContainerManagerController, distance: float32): bool {.impl: "containermanagercontroller_isValid".} =
  if self.containerManagerModel.lock() == nil:
    return false
  self.containerManagerModel.lock().isValid(distance)

proc closeContainers(self: ContainerManagerController) {.impl: "containermanagercontroller_closeContainers".} =
  if self.containerManagerModel.lock() != nil:
    let player = self.containerManagerModel.lock().getPlayer()
    for controller in self.containers.values:
      if controller.getDropItemsOnDelete():
        for item in controller.getContainerModel().getItems():
          var copy = initItemInstance(item)
          if not player.add(copy):
            player.drop(item, false)
  self.containers.clear()

proc getBlockName(self: ContainerManagerController, pos: BlockPos): string {.impl: "containermanagercontroller_getBlockName".} =
  if self.containerManagerModel.lock() == nil:
    return ""
  self.containerManagerModel.lock().getBlockName(pos)

proc getEntityName(self: ContainerManagerController, id: EntityUniqueID): string {.impl: "containermanagercontroller_getEntityName".} =
  if self.containerManagerModel.lock() == nil:
    return ""
  self.containerManagerModel.lock().getEntityName(id)

proc addContainer(self: ContainerManagerController, controller: ContainerController) {.impl: "containermanagercontroller_addContainer".} =
  self.containers[controller.getContainerName()] = controller
